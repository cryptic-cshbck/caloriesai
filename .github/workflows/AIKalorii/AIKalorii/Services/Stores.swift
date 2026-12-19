import Foundation

/// Хранилище целей по калориям и БЖУ (UserDefaults).
struct GoalsStore {
    private let defaults: UserDefaults
    private let key = "goals.daily.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> DailyGoals {
        guard let data = defaults.data(forKey: key),
              let goals = try? JSONDecoder().decode(DailyGoals.self, from: data),
              goals.isValid
        else {
            return .default
        }
        return goals.normalized()
    }

    func save(_ goals: DailyGoals) {
        guard goals.isValid, let data = try? JSONEncoder().encode(goals.normalized()) else { return }
        defaults.set(data, forKey: key)
    }
}

/// Хранилище настроек ИИ: Base URL и модель — в UserDefaults, API-ключ — в Keychain.
struct AISettingsStore {
    private let defaults: UserDefaults
    private let keychain: KeychainStore

    private enum Keys {
        static let baseURL = "ai.baseURL.v1"
        static let model = "ai.model.v1"
        static let apiKeyAccount = "ai.apiKey"
    }

    init(defaults: UserDefaults = .standard, keychain: KeychainStore = KeychainStore()) {
        self.defaults = defaults
        self.keychain = keychain
    }

    func load() -> AIConfiguration {
        let baseURL = defaults.string(forKey: Keys.baseURL) ?? AIConfiguration.defaultBaseURL
        let model = defaults.string(forKey: Keys.model) ?? AIConfiguration.defaultModel
        let apiKey = keychain.string(for: Keys.apiKeyAccount) ?? ""
        return AIConfiguration(
            baseURL: baseURL.isEmpty ? AIConfiguration.defaultBaseURL : baseURL,
            model: model.isEmpty ? AIConfiguration.defaultModel : model,
            apiKey: apiKey
        )
    }

    /// Сохраняет Base URL и модель в UserDefaults, ключ — в Keychain.
    /// Возвращает false, если не удалось записать ключ в Keychain.
    @discardableResult
    func save(_ configuration: AIConfiguration) -> Bool {
        let baseURL = configuration.normalizedBaseURL.isEmpty
            ? AIConfiguration.defaultBaseURL
            : configuration.normalizedBaseURL
        let model = configuration.trimmedModel.isEmpty
            ? AIConfiguration.defaultModel
            : configuration.trimmedModel

        defaults.set(baseURL, forKey: Keys.baseURL)
        defaults.set(model, forKey: Keys.model)

        return keychain.set(configuration.trimmedAPIKey, for: Keys.apiKeyAccount)
    }
}
