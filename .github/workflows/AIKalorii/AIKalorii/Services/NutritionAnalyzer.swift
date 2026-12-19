import Foundation

/// Входные данные для распознавания: фото (JPEG), текст или всё вместе.
struct AnalysisInput: Sendable {
    var imageJPEG: Data?
    var text: String?

    var trimmedText: String? {
        let value = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    var hasImage: Bool {
        guard let imageJPEG else { return false }
        return !imageJPEG.isEmpty
    }

    var hasText: Bool {
        trimmedText != nil
    }

    var isEmpty: Bool {
        !hasImage && !hasText
    }
}

/// Общий протокол анализатора питания.
/// Реализации: OpenAI-совместимый клиент и демо-клиент без сети.
protocol NutritionAnalyzer: Sendable {
    func analyze(_ input: AnalysisInput, configuration: AIConfiguration) async throws -> NutritionAnalysis
}

/// Результат проверки подключения к API.
struct ConnectionTestResult: Equatable, Sendable {
    let message: String
    let modelAvailable: Bool?
}

enum NutritionAnalyzerError: LocalizedError, Equatable {
    case emptyInput
    case missingAPIKey
    case missingModel
    case invalidBaseURL
    case invalidResponse
    case noContent
    case http(status: Int, message: String?)
    case parsing(String)
    case connection(String)

    var errorDescription: String? {
        switch self {
        case .emptyInput:
            return "Добавьте фото блюда или опишите его текстом."
        case .missingAPIKey:
            return "Не указан API-ключ. Откройте «Настройки» → «ИИ», сохраните ключ или нажмите «Тест без API»."
        case .missingModel:
            return "Не указано название модели. Откройте «Настройки» → «ИИ» и укажите модель, например gpt-4o-mini."
        case .invalidBaseURL:
            return "Некорректный API Base URL. Пример: https://api.openai.com/v1"
        case .invalidResponse:
            return "Сервер вернул некорректный ответ. Проверьте Base URL и название модели."
        case .noContent:
            return "Модель вернула пустой ответ. Попробуйте ещё раз или выберите другую модель."
        case let .http(status, message):
            switch status {
            case 401:
                return "Неверный API-ключ (401). Проверьте ключ в «Настройках»."
            case 403:
                return "Доступ запрещён (403). Проверьте права API-ключа и доступ к модели."
            case 404:
                return "Адрес или модель не найдены (404). Проверьте Base URL и название модели."
            case 429:
                return "Превышен лимит запросов или закончилась квота (429). Попробуйте позже."
            case 500...599:
                return "Ошибка на стороне сервера (\(status)). Попробуйте позже."
            default:
                if let message, !message.isEmpty {
                    return "Ошибка API (\(status)): \(message)"
                }
                return "Ошибка API (код \(status))."
            }
        case let .parsing(message):
            return message
        case let .connection(message):
            return message
        }
    }
}
