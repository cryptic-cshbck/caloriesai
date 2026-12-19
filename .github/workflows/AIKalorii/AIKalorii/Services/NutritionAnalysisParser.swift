import Foundation

/// Извлекает и разбирает строгий JSON из ответа модели.
/// Модель может обернуть JSON в ```json ... ``` или добавить текст вокруг — парсер это переживёт.
enum NutritionAnalysisParser {
    static func parse(_ raw: String) throws -> NutritionAnalysis {
        let objects = extractJSONObjects(from: raw)
        guard !objects.isEmpty else {
            throw NutritionAnalyzerError.parsing(
                "Модель вернула ответ не в формате JSON. Попробуйте ещё раз или выберите другую модель."
            )
        }

        let decoder = JSONDecoder()
        for object in objects {
            if let data = object.data(using: .utf8),
               let analysis = try? decoder.decode(NutritionAnalysis.self, from: data) {
                return analysis
            }
        }

        throw NutritionAnalyzerError.parsing(
            "Не удалось разобрать ответ модели. Убедитесь, что выбрана модель с поддержкой JSON, и попробуйте ещё раз."
        )
    }

    /// Находит все сбалансированные JSON-объекты верхнего уровня (с учётом строк и экранирования).
    static func extractJSONObjects(from raw: String) -> [String] {
        var results: [String] = []
        var current = ""
        var depth = 0
        var inString = false
        var escaped = false

        for character in raw {
            if depth == 0 {
                if character == "{" {
                    current = "{"
                    depth = 1
                }
                continue
            }

            current.append(character)

            if inString {
                if escaped {
                    escaped = false
                } else if character == "\\" {
                    escaped = true
                } else if character == "\"" {
                    inString = false
                }
                continue
            }

            switch character {
            case "\"":
                inString = true
            case "{":
                depth += 1
            case "}":
                depth -= 1
                if depth == 0 {
                    results.append(current)
                    current = ""
                }
            default:
                break
            }
        }

        return results
    }
}
