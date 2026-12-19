import Foundation

/// Уверенность ИИ в оценке блюда.
enum Confidence: String, Codable, CaseIterable, Hashable, Sendable {
    case low = "низкая"
    case medium = "средняя"
    case high = "высокая"

    var title: String {
        switch self {
        case .low: return "Низкая"
        case .medium: return "Средняя"
        case .high: return "Высокая"
        }
    }

    /// Разбор значения из ответа модели (русские и английские варианты).
    static func parse(_ raw: String?) -> Confidence {
        guard let raw else { return .medium }
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if value.hasPrefix("высок") || value.hasPrefix("high") { return .high }
        if value.hasPrefix("низк") || value.hasPrefix("low") { return .low }
        return .medium
    }
}

/// Результат распознавания блюда, который возвращает анализатор.
struct NutritionAnalysis: Decodable, Hashable, Sendable {
    var dishName: String
    var calories: Int
    var proteinG: Double
    var carbsG: Double
    var fatG: Double
    var confidence: Confidence
    var assumptions: String

    enum CodingKeys: String, CodingKey {
        case dishName = "dish_name"
        case calories
        case proteinG = "protein_g"
        case carbsG = "carbs_g"
        case fatG = "fat_g"
        case confidence
        case assumptions
    }

    init(
        dishName: String,
        calories: Int,
        proteinG: Double,
        carbsG: Double,
        fatG: Double,
        confidence: Confidence,
        assumptions: String
    ) {
        self.dishName = dishName
        self.calories = calories
        self.proteinG = proteinG
        self.carbsG = carbsG
        self.fatG = fatG
        self.confidence = confidence
        self.assumptions = assumptions
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        let rawName = (try? container.decodeIfPresent(String.self, forKey: .dishName)) ?? ""
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)

        let rawCalories = try container.decodeFlexibleDoubleIfPresent(forKey: .calories)
        let rawProtein = try container.decodeFlexibleDoubleIfPresent(forKey: .proteinG)
        let rawCarbs = try container.decodeFlexibleDoubleIfPresent(forKey: .carbsG)
        let rawFat = try container.decodeFlexibleDoubleIfPresent(forKey: .fatG)

        // Если модель вернула только БЖУ, оцениваем калории по стандартным коэффициентам.
        let protein = max(rawProtein ?? 0, 0)
        let carbs = max(rawCarbs ?? 0, 0)
        let fat = max(rawFat ?? 0, 0)
        let computedCalories = 4 * protein + 4 * carbs + 9 * fat

        let hasAnyMacro = rawProtein != nil || rawCarbs != nil || rawFat != nil
        guard rawCalories != nil || hasAnyMacro else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: decoder.codingPath, debugDescription: "В ответе нет калорий и БЖУ")
            )
        }

        let caloriesValue = rawCalories ?? computedCalories

        self.dishName = name.isEmpty ? "Блюдо" : name
        self.calories = Int(min(max(caloriesValue, 0), 50_000).rounded())
        self.proteinG = Self.rounded(protein)
        self.carbsG = Self.rounded(carbs)
        self.fatG = Self.rounded(fat)

        let rawConfidence = try? container.decodeIfPresent(String.self, forKey: .confidence)
        self.confidence = Confidence.parse(rawConfidence)

        let rawAssumptions = try? container.decodeIfPresent(String.self, forKey: .assumptions)
        self.assumptions = (rawAssumptions ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func rounded(_ value: Double) -> Double {
        (value * 10).rounded() / 10
    }
}

private extension KeyedDecodingContainer {
    /// Читает число, даже если модель вернула его строкой («520», «24,5») или дробью.
    func decodeFlexibleDoubleIfPresent(forKey key: Key) throws -> Double? {
        // try? «сплющивает» вложенный Optional (SE-0230), поэтому здесь достаточно одного if let.
        if let value = try? decodeIfPresent(Double.self, forKey: key) {
            return value
        }
        if let value = try? decodeIfPresent(Int.self, forKey: key) {
            return Double(value)
        }
        if let value = try? decodeIfPresent(String.self, forKey: key) {
            let normalized = value
                .replacingOccurrences(of: ",", with: ".")
                .replacingOccurrences(of: "\u{00A0}", with: "")
                .replacingOccurrences(of: " ", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if let number = Double(normalized) {
                return number
            }
        }
        return nil
    }
}
