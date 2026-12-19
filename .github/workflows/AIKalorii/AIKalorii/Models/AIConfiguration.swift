import Foundation

/// Настройки подключения к OpenAI-совместимому API.
/// Ключ не хранится в исходном коде: пользователь вводит его в приложении.
struct AIConfiguration: Equatable, Hashable, Sendable {
    var baseURL: String
    var model: String
    var apiKey: String

    static let defaultBaseURL = "https://api.openai.com/v1"
    static let defaultModel = "gpt-4o-mini"

    static let `default` = AIConfiguration(
        baseURL: defaultBaseURL,
        model: defaultModel,
        apiKey: ""
    )

    var trimmedBaseURL: String {
        baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var trimmedModel: String {
        model.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var trimmedAPIKey: String {
        apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var hasAPIKey: Bool {
        !trimmedAPIKey.isEmpty
    }

    /// Нормализованный Base URL без завершающего «/».
    var normalizedBaseURL: String {
        var value = trimmedBaseURL
        while value.hasSuffix("/") {
            value.removeLast()
        }
        return value
    }

    /// Базовый адрес API без суффиксов `/chat/completions` и `/models`.
    var apiRoot: String {
        var value = normalizedBaseURL
        let lower = value.lowercased()
        for suffix in ["/chat/completions", "/models"] where lower.hasSuffix(suffix) {
            value.removeLast(suffix.count)
            break
        }
        while value.hasSuffix("/") {
            value.removeLast()
        }
        return value
    }

    /// Полный URL запроса распознавания: `{Base URL}/chat/completions`.
    var chatCompletionsURL: URL? {
        let root = apiRoot
        guard !root.isEmpty else { return nil }
        let lower = normalizedBaseURL.lowercased()
        let full = lower.hasSuffix("/chat/completions") ? normalizedBaseURL : root + "/chat/completions"
        return Self.validURL(from: full)
    }

    /// URL проверки подключения: `{Base URL}/models`.
    var modelsURL: URL? {
        let root = apiRoot
        guard !root.isEmpty else { return nil }
        return Self.validURL(from: root + "/models")
    }

    /// Ошибка в Base URL или nil, если адрес корректен.
    var baseURLValidationError: String? {
        let trimmed = trimmedBaseURL
        if trimmed.isEmpty {
            return "Укажите API Base URL, например https://api.openai.com/v1"
        }
        guard let url = Self.validURL(from: trimmed) else {
            return "Некорректный Base URL. Пример: https://api.openai.com/v1"
        }
        if url.scheme?.lowercased() == "http", url.host != "localhost", url.host != "127.0.0.1" {
            return "Base URL должен использовать HTTPS (HTTP допустим только для localhost)."
        }
        return nil
    }

    var modelValidationError: String? {
        trimmedModel.isEmpty ? "Укажите название модели, например gpt-4o-mini" : nil
    }

    var keyValidationError: String? {
        hasAPIKey ? nil : "Введите API-ключ."
    }

    private static func validURL(from string: String) -> URL? {
        guard let url = URL(string: string),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host, !host.isEmpty
        else {
            return nil
        }
        return url
    }
}
