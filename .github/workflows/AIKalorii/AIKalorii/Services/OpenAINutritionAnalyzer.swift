import Foundation

/// Клиент к любому OpenAI-совместимому Vision API: `POST {Base URL}/chat/completions`.
struct OpenAINutritionAnalyzer: NutritionAnalyzer {
    private let session: URLSession

    init(session: URLSession = OpenAINutritionAnalyzer.makeSession()) {
        self.session = session
    }

    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 90
        configuration.timeoutIntervalForResource = 120
        configuration.waitsForConnectivity = false
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: configuration)
    }

    // MARK: - Системный промпт

    static let systemPrompt = """
    Ты — опытный диетолог и эксперт по распознаванию еды по фотографиям и описаниям. Твоя задача — оценить калорийность и пищевую ценность (КБЖУ) приёма пищи и вернуть результат строго в формате JSON на русском языке.

    Правила:
    1. Определи блюдо (или список блюд) и оцени суммарные показатели для всего приёма пищи, который видит или описывает пользователь.
    2. Если на фото или в описании несколько продуктов или блюд — суммируй их в один общий результат.
    3. Если указан вес, количество штук или порций — учитывай их. Если не указано — исходи из типичной порции и перечисли допущения.
    4. Учитывай скрытые ингредиенты (масло, соусы, сахар, молоко, сыр), если они вероятны, и указывай это в assumptions.
    5. Поле calories — целое число килокалорий для всего приёма пищи.
    6. Поля protein_g, carbs_g, fat_g — числа в граммах (можно с десятичной частью).
    7. Поле confidence — строго одно из значений: "низкая", "средняя", "высокая". Используй "низкая", если блюдо или порция определены неуверенно.
    8. Поле dish_name — короткое название блюда на русском языке (2–6 слов).
    9. Поле assumptions — одно короткое предложение на русском языке с допущениями (например, «учтено 1 ч.л. масла, порция 250 г»). Если допущений нет — пустая строка.
    10. Не добавляй markdown, комментарии и любой текст вне JSON.

    Ответь строго одним JSON-объектом такого вида:
    {"dish_name": "строка на русском", "calories": 0, "protein_g": 0.0, "carbs_g": 0.0, "fat_g": 0.0, "confidence": "средняя", "assumptions": "краткое пояснение на русском"}
    """

    // MARK: - Распознавание

    func analyze(_ input: AnalysisInput, configuration: AIConfiguration) async throws -> NutritionAnalysis {
        guard !input.isEmpty else { throw NutritionAnalyzerError.emptyInput }
        guard configuration.hasAPIKey else { throw NutritionAnalyzerError.missingAPIKey }
        guard !configuration.trimmedModel.isEmpty else { throw NutritionAnalyzerError.missingModel }
        guard let url = configuration.chatCompletionsURL else { throw NutritionAnalyzerError.invalidBaseURL }

        let payload = ChatRequest(
            model: configuration.trimmedModel,
            messages: [
                ChatRequest.Message(role: "system", content: .text(Self.systemPrompt)),
                ChatRequest.Message(role: "user", content: Self.userContent(for: input))
            ]
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(configuration.trimmedAPIKey)", forHTTPHeaderField: "Authorization")
        do {
            request.httpBody = try JSONEncoder().encode(payload)
        } catch {
            throw NutritionAnalyzerError.connection("Не удалось подготовить запрос к API.")
        }

        let (data, response) = try await perform(request)
        try Self.validate(response: response, data: data)

        guard let completion = try? JSONDecoder().decode(ChatResponse.self, from: data) else {
            throw NutritionAnalyzerError.invalidResponse
        }
        guard let content = completion.firstContent?.trimmingCharacters(in: .whitespacesAndNewlines),
              !content.isEmpty
        else {
            throw NutritionAnalyzerError.noContent
        }

        return try NutritionAnalysisParser.parse(content)
    }

    // MARK: - Проверка подключения

    /// Проверяет подключение запросом `GET {Base URL}/models` с текущими Base URL, ключом и моделью.
    func testConnection(configuration: AIConfiguration) async throws -> ConnectionTestResult {
        guard configuration.hasAPIKey else { throw NutritionAnalyzerError.missingAPIKey }
        guard !configuration.trimmedModel.isEmpty else { throw NutritionAnalyzerError.missingModel }
        guard let url = configuration.modelsURL else { throw NutritionAnalyzerError.invalidBaseURL }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 25
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(configuration.trimmedAPIKey)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await perform(request)
        try Self.validate(response: response, data: data)

        let model = configuration.trimmedModel
        let modelIDs = Self.extractModelIDs(from: data)

        if let modelIDs, !modelIDs.isEmpty {
            let target = model.lowercased()
            // Точное совпадение или датированный снапшот вида «gpt-4o-mini-2024-07-18».
            // Варианты вроде «gpt-4o-mini-tts» не считаем той же моделью.
            let isAvailable = modelIDs.contains { id in
                let lower = id.lowercased()
                if lower == target { return true }
                guard lower.hasPrefix(target + "-") else { return false }
                let suffix = lower.dropFirst(target.count + 1)
                return !suffix.isEmpty && suffix.allSatisfy { $0.isNumber || $0 == "-" }
            }
            if isAvailable {
                return ConnectionTestResult(
                    message: "Подключение работает. Модель «\(model)» доступна.",
                    modelAvailable: true
                )
            }
            return ConnectionTestResult(
                message: "Подключение работает, но модель «\(model)» не найдена среди доступных (\(modelIDs.count)). Проверьте название модели.",
                modelAvailable: false
            )
        }

        return ConnectionTestResult(
            message: "Подключение работает (HTTP 200). Список моделей недоступен для проверки — убедитесь, что модель «\(model)» существует.",
            modelAvailable: nil
        )
    }

    // MARK: - Сборка пользовательского сообщения

    static func userContent(for input: AnalysisInput) -> ChatRequest.MessageContent {
        let description: String
        if let text = input.trimmedText {
            description = "Описание приёма пищи от пользователя: «\(text)». Оцени суммарные калории и БЖУ."
        } else {
            description = "Определи блюдо на фотографии и оцени его калории и БЖУ."
        }

        if let image = input.imageJPEG, !image.isEmpty {
            let caption = input.hasText ? "Фотография приёма пищи. " + description : description
            return .parts([.text(caption), .image(image)])
        }
        return .text(description)
    }

    // MARK: - Сеть

    private func perform(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError {
            if error.code == .cancelled { throw CancellationError() }
            throw NutritionAnalyzerError.connection(Self.message(for: error))
        } catch {
            throw NutritionAnalyzerError.connection("Сетевая ошибка: \(error.localizedDescription)")
        }
    }

    static func message(for error: URLError) -> String {
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff:
            return "Нет подключения к интернету. Проверьте сеть и повторите попытку."
        case .timedOut:
            return "Сервер не ответил вовремя. Попробуйте позже или проверьте Base URL."
        case .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
            return "Не удалось подключиться к серверу. Проверьте Base URL и подключение к интернету."
        case .unsupportedURL, .badURL:
            return "Некорректный адрес сервера. Проверьте Base URL."
        case .secureConnectionFailed, .serverCertificateUntrusted, .serverCertificateHasBadDate,
             .serverCertificateNotYetValid, .serverCertificateHasUnknownRoot:
            return "Не удалось установить защищённое соединение с сервером. Проверьте адрес и сертификат."
        default:
            return "Сетевая ошибка: \(error.localizedDescription)"
        }
    }

    static func validate(response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else {
            throw NutritionAnalyzerError.invalidResponse
        }
        guard (200...299).contains(http.statusCode) else {
            throw NutritionAnalyzerError.http(status: http.statusCode, message: extractErrorMessage(from: data))
        }
    }

    static func extractErrorMessage(from data: Data) -> String? {
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let error = json["error"] as? [String: Any], let message = error["message"] as? String {
                return truncated(message)
            }
            if let error = json["error"] as? String {
                return truncated(error)
            }
            if let message = json["message"] as? String {
                return truncated(message)
            }
            if let detail = json["detail"] as? String {
                return truncated(detail)
            }
        }
        guard let raw = String(data: data, encoding: .utf8) else { return nil }
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? nil : truncated(cleaned)
    }

    private static func truncated(_ value: String) -> String {
        let singleLine = value
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return singleLine.count > 300 ? String(singleLine.prefix(300)) + "…" : singleLine
    }

    static func extractModelIDs(from data: Data) -> [String]? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let items = json["data"] as? [[String: Any]]
        else {
            return nil
        }
        let ids = items.compactMap { $0["id"] as? String }
        return ids.isEmpty ? nil : ids
    }
}

// MARK: - Модели запроса и ответа

struct ChatRequest: Encodable {
    let model: String
    let messages: [Message]

    struct Message: Encodable {
        let role: String
        let content: MessageContent
    }

    enum MessageContent: Encodable {
        case text(String)
        case parts([ContentPart])

        func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            switch self {
            case let .text(value):
                try container.encode(value)
            case let .parts(parts):
                try container.encode(parts)
            }
        }
    }

    struct ContentPart: Encodable {
        let type: String
        let text: String?
        let imageURL: ImageURL?

        enum CodingKeys: String, CodingKey {
            case type
            case text
            case imageURL = "image_url"
        }

        static func text(_ value: String) -> ContentPart {
            ContentPart(type: "text", text: value, imageURL: nil)
        }

        static func image(_ jpegData: Data) -> ContentPart {
            let base64 = jpegData.base64EncodedString()
            return ContentPart(
                type: "image_url",
                text: nil,
                imageURL: ImageURL(url: "data:image/jpeg;base64,\(base64)")
            )
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(type, forKey: .type)
            if let text {
                try container.encode(text, forKey: .text)
            }
            if let imageURL {
                try container.encode(imageURL, forKey: .imageURL)
            }
        }
    }

    struct ImageURL: Encodable {
        let url: String
    }
}

struct ChatResponse: Decodable {
    struct Choice: Decodable {
        let message: ResponseMessage
    }

    struct ResponseMessage: Decodable {
        let content: String?

        enum CodingKeys: String, CodingKey {
            case content
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            if let text = try? container.decodeIfPresent(String.self, forKey: .content) {
                self.content = text
                return
            }
            if let parts = try? container.decodeIfPresent([Part].self, forKey: .content) {
                let joined = parts.compactMap(\.text).joined()
                self.content = joined.isEmpty ? nil : joined
                return
            }
            self.content = nil
        }

        struct Part: Decodable {
            let text: String?
        }
    }

    let choices: [Choice]

    var firstContent: String? {
        choices.first?.message.content
    }
}
