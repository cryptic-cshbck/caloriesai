import Foundation
import SwiftData

/// Откуда появилась запись.
enum MealSource: String, Codable, CaseIterable, Hashable, Sendable {
    case manual
    case aiText
    case aiPhoto
    case aiMixed
    case demo

    var title: String {
        switch self {
        case .manual: return "Вручную"
        case .aiText: return "ИИ по тексту"
        case .aiPhoto: return "ИИ по фото"
        case .aiMixed: return "ИИ по фото и тексту"
        case .demo: return "Демо-режим"
        }
    }

    var iconName: String {
        switch self {
        case .manual: return "square.and.pencil"
        case .aiText: return "text.bubble.fill"
        case .aiPhoto: return "camera.fill"
        case .aiMixed: return "sparkles"
        case .demo: return "flask.fill"
        }
    }

    var isDemo: Bool { self == .demo }

    var isAI: Bool {
        switch self {
        case .aiText, .aiPhoto, .aiMixed: return true
        case .manual, .demo: return false
        }
    }
}

/// Приём пищи в локальной базе SwiftData.
@Model
final class MealEntry {
    var id: UUID = UUID()
    var name: String = ""
    var calories: Int = 0
    var protein: Double = 0
    var carbs: Double = 0
    var fat: Double = 0
    var date: Date = Date()
    var createdAt: Date = Date()
    var confidenceRaw: String?
    var assumptions: String?
    var sourceRaw: String?

    init(
        id: UUID = UUID(),
        name: String,
        calories: Int,
        protein: Double,
        carbs: Double,
        fat: Double,
        date: Date = Date(),
        createdAt: Date = Date(),
        confidence: Confidence? = nil,
        assumptions: String? = nil,
        source: MealSource = .manual
    ) {
        self.id = id
        self.name = name
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.date = date
        self.createdAt = createdAt
        self.confidenceRaw = confidence?.rawValue
        self.assumptions = assumptions
        self.sourceRaw = source.rawValue
    }

    var confidence: Confidence? {
        get { confidenceRaw.flatMap(Confidence.init(rawValue:)) }
        set { confidenceRaw = newValue?.rawValue }
    }

    var source: MealSource {
        get { sourceRaw.flatMap(MealSource.init(rawValue:)) ?? .manual }
        set { sourceRaw = newValue.rawValue }
    }
}
