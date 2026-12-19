import Foundation

/// Суточные цели по калориям и БЖУ (в граммах).
struct DailyGoals: Codable, Equatable, Hashable, Sendable {
    var calories: Int
    var protein: Double
    var fat: Double
    var carbs: Double

    static let `default` = DailyGoals(calories: 2000, protein: 120, fat: 67, carbs: 230)

    var isValid: Bool {
        calories > 0 && protein >= 0 && fat >= 0 && carbs >= 0
    }

    func normalized() -> DailyGoals {
        DailyGoals(
            calories: min(max(calories, 500), 15_000),
            protein: min(max(protein, 0), 1_000),
            fat: min(max(fat, 0), 1_000),
            carbs: min(max(carbs, 0), 1_500)
        )
    }
}
