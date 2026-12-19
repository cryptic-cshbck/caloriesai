import Foundation
import Observation

/// Состояние экрана «Настройки».
@MainActor
@Observable
final class SettingsViewModel {
    enum ConnectionState: Equatable {
        case idle
        case success(String)
        case warning(String)
        case failure(String)

        var message: String? {
            switch self {
            case .idle: return nil
            case let .success(message), let .warning(message), let .failure(message): return message
            }
        }
    }

    var goals: DailyGoals
    var baseURL: String
    var model: String
    var apiKey: String
    var isTestingConnection = false
    var connectionState: ConnectionState = .idle
    var errorMessage: String?

    private let analyzer: OpenAINutritionAnalyzer

    init(settings: AppSettings, analyzer: OpenAINutritionAnalyzer = OpenAINutritionAnalyzer()) {
        self.goals = settings.goals
        self.baseURL = settings.ai.baseURL
        self.model = settings.ai.model
        self.apiKey = settings.ai.apiKey
        self.analyzer = analyzer
    }

    var draftConfiguration: AIConfiguration {
        AIConfiguration(baseURL: baseURL, model: model, apiKey: apiKey)
    }

    /// Проверка полей перед сохранением: цели должны быть положительными,
    /// Base URL и модель — заполнены корректно. Пустой API-ключ допустим.
    var savingValidationError: String? {
        if goals.calories <= 0 {
            return "Цель по калориям должна быть больше нуля."
        }
        if goals.protein < 0 || goals.fat < 0 || goals.carbs < 0 {
            return "Цели по БЖУ не могут быть отрицательными."
        }
        if let error = draftConfiguration.baseURLValidationError {
            return error
        }
        if let error = draftConfiguration.modelValidationError {
            return error
        }
        return nil
    }

    /// Проверка подключения с текущими (ещё не сохранёнными) значениями полей.
    func testConnection() async {
        guard !isTestingConnection else { return }
        connectionState = .idle

        let configuration = draftConfiguration

        if let error = configuration.keyValidationError {
            connectionState = .failure(error)
            return
        }
        if let error = configuration.baseURLValidationError {
            connectionState = .failure(error)
            return
        }
        if let error = configuration.modelValidationError {
            connectionState = .failure(error)
            return
        }

        isTestingConnection = true
        defer { isTestingConnection = false }

        do {
            let result = try await analyzer.testConnection(configuration: configuration)
            if result.modelAvailable == false {
                connectionState = .warning(result.message)
            } else {
                connectionState = .success(result.message)
            }
        } catch is CancellationError {
            connectionState = .idle
        } catch {
            connectionState = .failure(AddMealViewModel.message(for: error))
        }
    }

    /// Сохраняет настройки. Возвращает false при ошибке валидации или записи ключа в Keychain.
    @discardableResult
    func save(into settings: AppSettings) -> Bool {
        errorMessage = nil

        if let validationError = savingValidationError {
            errorMessage = validationError
            return false
        }

        let normalizedGoals = goals.normalized()
        settings.updateGoals(normalizedGoals)
        goals = normalizedGoals

        let keychainSaved = settings.updateAI(draftConfiguration)
        if !keychainSaved {
            errorMessage = "Не удалось сохранить API-ключ в связке ключей. Остальные настройки сохранены — попробуйте ввести ключ ещё раз."
            return false
        }
        return true
    }
}
