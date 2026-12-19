import Foundation

/// Черновик приёма пищи: используется на экране проверки результата ИИ
/// и при редактировании существующей записи.
struct DraftMeal: Identifiable, Hashable {
    var id: UUID
    var name: String
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var date: Date
    var confidence: Confidence?
    var assumptions: String
    var source: MealSource

    init(
        id: UUID = UUID(),
        name: String,
        calories: Double,
        protein: Double,
        carbs: Double,
        fat: Double,
        date: Date,
        confidence: Confidence? = nil,
        assumptions: String = "",
        source: MealSource = .manual
    ) {
        self.id = id
        self.name = name
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.date = date
        self.confidence = confidence
        self.assumptions = assumptions
        self.source = source
    }

    init(analysis: NutritionAnalysis, date: Date, isDemo: Bool, hadPhoto: Bool, hadText: Bool) {
        let source: MealSource
        if isDemo {
            source = .demo
        } else if hadPhoto && hadText {
            source = .aiMixed
        } else if hadPhoto {
            source = .aiPhoto
        } else {
            source = .aiText
        }

        self.init(
            name: analysis.dishName,
            calories: Double(analysis.calories),
            protein: analysis.proteinG,
            carbs: analysis.carbsG,
            fat: analysis.fatG,
            date: date,
            confidence: analysis.confidence,
            assumptions: analysis.assumptions,
            source: source
        )
    }

    init(meal: MealEntry) {
        self.init(
            id: meal.id,
            name: meal.name,
            calories: Double(meal.calories),
            protein: meal.protein,
            carbs: meal.carbs,
            fat: meal.fat,
            date: meal.date,
            confidence: meal.confidence,
            assumptions: meal.assumptions ?? "",
            source: meal.source
        )
    }

    var isDemo: Bool { source.isDemo }

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var validationError: String? {
        trimmedName.isEmpty ? "Укажите название блюда." : nil
    }

    /// Приводит значения к допустимым диапазонам и создаёт запись SwiftData.
    func makeMealEntry() -> MealEntry {
        MealEntry(
            name: trimmedName,
            calories: Int(min(max(calories, 0), 50_000).rounded()),
            protein: Self.clampMacro(protein),
            carbs: Self.clampMacro(carbs),
            fat: Self.clampMacro(fat),
            date: date,
            confidence: confidence,
            assumptions: assumptions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? nil
                : assumptions.trimmingCharacters(in: .whitespacesAndNewlines),
            source: source
        )
    }

    /// Переносит изменения черновика в существующую запись.
    func apply(to meal: MealEntry) {
        meal.name = trimmedName
        meal.calories = Int(min(max(calories, 0), 50_000).rounded())
        meal.protein = Self.clampMacro(protein)
        meal.carbs = Self.clampMacro(carbs)
        meal.fat = Self.clampMacro(fat)
        meal.date = date
        meal.confidence = confidence
        meal.assumptions = assumptions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? nil
            : assumptions.trimmingCharacters(in: .whitespacesAndNewlines)
        meal.source = source
    }

    private static func clampMacro(_ value: Double) -> Double {
        let clamped = min(max(value, 0), 5_000)
        return (clamped * 10).rounded() / 10
    }
}

/// Суммарные показатели за день.
struct DayTotals: Equatable, Sendable {
    var calories: Int = 0
    var protein: Double = 0
    var fat: Double = 0
    var carbs: Double = 0

    init(meals: [MealEntry]) {
        for meal in meals {
            calories += meal.calories
            protein += meal.protein
            fat += meal.fat
            carbs += meal.carbs
        }
    }

    init(calories: Int = 0, protein: Double = 0, fat: Double = 0, carbs: Double = 0) {
        self.calories = calories
        self.protein = protein
        self.fat = fat
        self.carbs = carbs
    }
}
