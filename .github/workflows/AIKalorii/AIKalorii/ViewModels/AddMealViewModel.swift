import Foundation
import Observation
import SwiftData
import SwiftUI
import UIKit

/// Режим, с которым открывается лист добавления приёма пищи.
enum AddMealFocus: Hashable {
    case photo
    case text
}

/// Состояние листа добавления через ИИ: ввод → запрос → проверка → сохранение.
@MainActor
@Observable
final class AddMealViewModel {
    var text: String = ""
    var selectedImage: UIImage?
    var isAnalyzing = false
    var isDemoLoading = false
    var isCameraPresented = false
    var isLoadingPhoto = false
    var errorMessage: String?
    var pendingDraft: DraftMeal?

    let preferredFocus: AddMealFocus
    let defaultDate: Date

    private let openAIAnalyzer: NutritionAnalyzer
    private let mockAnalyzer: NutritionAnalyzer

    init(
        preferredFocus: AddMealFocus,
        defaultDate: Date,
        openAIAnalyzer: NutritionAnalyzer = OpenAINutritionAnalyzer(),
        mockAnalyzer: NutritionAnalyzer = MockNutritionAnalyzer()
    ) {
        self.preferredFocus = preferredFocus
        self.defaultDate = defaultDate
        self.openAIAnalyzer = openAIAnalyzer
        self.mockAnalyzer = mockAnalyzer
    }

    var isBusy: Bool {
        isAnalyzing || isDemoLoading
    }

    var trimmedText: String? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    var hasInput: Bool {
        selectedImage != nil || trimmedText != nil
    }

    var canAnalyze: Bool {
        hasInput && !isBusy
    }

    /// Собирает входные данные: сжимает фото (JPEG, ≤1024 px, качество 0.7).
    private func makeInput() -> AnalysisInput? {
        guard hasInput else { return nil }
        var jpeg: Data?
        if let image = selectedImage {
            jpeg = ImageCompressor.compress(image)
            guard let jpeg, !jpeg.isEmpty else { return nil }
        }
        return AnalysisInput(imageJPEG: jpeg, text: trimmedText)
    }

    /// Распознавание через OpenAI-совместимый API.
    func analyze(configuration: AIConfiguration) async {
        guard !isBusy else { return }
        errorMessage = nil

        guard hasInput else {
            errorMessage = NutritionAnalyzerError.emptyInput.errorDescription
            return
        }
        guard configuration.hasAPIKey else {
            errorMessage = NutritionAnalyzerError.missingAPIKey.errorDescription
            return
        }
        guard let input = makeInput() else {
            errorMessage = "Не удалось обработать фото. Выберите другое изображение."
            return
        }

        isAnalyzing = true
        defer { isAnalyzing = false }

        do {
            let analysis = try await openAIAnalyzer.analyze(input, configuration: configuration)
            pendingDraft = DraftMeal(
                analysis: analysis,
                date: defaultDate,
                isDemo: false,
                hadPhoto: selectedImage != nil,
                hadText: trimmedText != nil
            )
        } catch is CancellationError {
            // Запрос отменён — ничего не показываем.
        } catch {
            errorMessage = Self.message(for: error)
        }
    }

    /// Демо-режим «Тест без API»: MockNutritionAnalyzer, без сети и без ключа.
    func analyzeDemo() async {
        guard !isBusy else { return }
        errorMessage = nil

        guard hasInput else {
            errorMessage = NutritionAnalyzerError.emptyInput.errorDescription
            return
        }
        guard let input = makeInput() else {
            errorMessage = "Не удалось обработать фото. Выберите другое изображение."
            return
        }

        isDemoLoading = true
        defer { isDemoLoading = false }

        do {
            let analysis = try await mockAnalyzer.analyze(input, configuration: .default)
            pendingDraft = DraftMeal(
                analysis: analysis,
                date: defaultDate,
                isDemo: true,
                hadPhoto: selectedImage != nil,
                hadText: trimmedText != nil
            )
        } catch is CancellationError {
            // Отмена.
        } catch {
            errorMessage = Self.message(for: error)
        }
    }

    /// Сохраняет проверенный черновик в SwiftData.
    @discardableResult
    func save(_ draft: DraftMeal, in context: ModelContext) -> Bool {
        guard draft.validationError == nil else {
            errorMessage = draft.validationError
            return false
        }

        let entry = draft.makeMealEntry()
        context.insert(entry)
        do {
            try context.save()
            return true
        } catch {
            context.delete(entry)
            errorMessage = "Не удалось сохранить приём пищи: \(error.localizedDescription)"
            return false
        }
    }

    static func message(for error: Error) -> String {
        if let localized = error as? LocalizedError, let description = localized.errorDescription {
            return description
        }
        return error.localizedDescription
    }
}
