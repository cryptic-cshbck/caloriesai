import Foundation

/// Демо-анализатор («Тест без API»): не обращается к сети и не требует ключа.
/// Возвращает правдоподобный результат по ключевым словам, чтобы можно было
/// проверить весь интерфейс сразу после установки.
struct MockNutritionAnalyzer: NutritionAnalyzer {
    var delayNanoseconds: UInt64 = 900_000_000

    func analyze(_ input: AnalysisInput, configuration: AIConfiguration) async throws -> NutritionAnalysis {
        guard !input.isEmpty else { throw NutritionAnalyzerError.emptyInput }

        if delayNanoseconds > 0 {
            try await Task.sleep(nanoseconds: delayNanoseconds)
        }

        let text = (input.trimmedText ?? "").lowercased()
        if let sample = Self.matchSample(in: text) {
            return sample
        }

        return Self.fallback(for: input)
    }

    // MARK: - Демо-блюда

    private static let samples: [(keywords: [String], analysis: NutritionAnalysis)] = [
        (
            ["яйц", "тост", "авокадо", "латте"],
            NutritionAnalysis(
                dishName: "Яйца, тост с авокадо и латте",
                calories: 540,
                proteinG: 25.5,
                carbsG: 39.5,
                fatG: 31.0,
                confidence: .medium,
                assumptions: "Демо-режим: учтены 2 жареных яйца, 1 тост с 1/4 авокадо и латте 250 мл без сахара."
            )
        ),
        (
            ["куриц", "грудк", "рис", "греч", "гарнир"],
            NutritionAnalysis(
                dishName: "Куриная грудка с гарниром",
                calories: 480,
                proteinG: 42.0,
                carbsG: 48.0,
                fatG: 12.0,
                confidence: .medium,
                assumptions: "Демо-режим: 150 г куриной грудки, 150 г готового гарнира и 1 ч.л. масла."
            )
        ),
        (
            ["борщ", "суп", "щи", "бульон"],
            NutritionAnalysis(
                dishName: "Суп с хлебом и сметаной",
                calories: 330,
                proteinG: 11.0,
                carbsG: 40.0,
                fatG: 14.0,
                confidence: .medium,
                assumptions: "Демо-режим: порция 300 мл, 1 ст.л. сметаны и ломтик хлеба."
            )
        ),
        (
            ["салат", "овощ"],
            NutritionAnalysis(
                dishName: "Овощной салат с маслом",
                calories: 180,
                proteinG: 3.5,
                carbsG: 9.0,
                fatG: 14.5,
                confidence: .medium,
                assumptions: "Демо-режим: порция 200 г и 1 ст.л. растительного масла."
            )
        ),
        (
            ["пицц"],
            NutritionAnalysis(
                dishName: "Пицца, два куска",
                calories: 560,
                proteinG: 24.0,
                carbsG: 62.0,
                fatG: 22.0,
                confidence: .medium,
                assumptions: "Демо-режим: 2 куска пиццы с сыром и колбасой, около 230 г."
            )
        ),
        (
            ["творог", "йогурт"],
            NutritionAnalysis(
                dishName: "Творог 5% с ягодами",
                calories: 230,
                proteinG: 20.0,
                carbsG: 18.0,
                fatG: 9.5,
                confidence: .high,
                assumptions: "Демо-режим: 150 г творога 5% и 80 г ягод без сахара."
            )
        ),
        (
            ["бутерброд", "сэндвич", "сандвич"],
            NutritionAnalysis(
                dishName: "Бутерброд с колбасой и сыром",
                calories: 380,
                proteinG: 17.0,
                carbsG: 34.0,
                fatG: 19.0,
                confidence: .medium,
                assumptions: "Демо-режим: 2 ломтика хлеба, 40 г колбасы, 30 г сыра и немного масла."
            )
        ),
        (
            ["банан", "яблок", "фрукт", "апельсин"],
            NutritionAnalysis(
                dishName: "Фрукты",
                calories: 95,
                proteinG: 1.2,
                carbsG: 22.0,
                fatG: 0.3,
                confidence: .high,
                assumptions: "Демо-режим: один средний фрукт весом около 150 г."
            )
        )
    ]

    private static func matchSample(in text: String) -> NutritionAnalysis? {
        guard !text.isEmpty else { return nil }
        for sample in samples where sample.keywords.contains(where: { text.contains($0) }) {
            return sample.analysis
        }
        return nil
    }

    private static func fallback(for input: AnalysisInput) -> NutritionAnalysis {
        let name: String
        if let original = input.trimmedText {
            let singleLine = original
                .replacingOccurrences(of: "\n", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let short = singleLine.count > 42
                ? String(singleLine.prefix(42)).trimmingCharacters(in: .whitespaces) + "…"
                : singleLine
            name = "\(short) (демо)"
        } else {
            name = "Блюдо на фото (демо)"
        }

        let calories = input.hasImage ? 420 : 350

        return NutritionAnalysis(
            dishName: name,
            calories: calories,
            proteinG: 22.0,
            carbsG: 44.0,
            fatG: 16.0,
            confidence: .medium,
            assumptions: "Демо-режим без обращения к ИИ: усреднённая оценка для порции около 300 г. Проверьте и при необходимости поправьте значения."
        )
    }
}
