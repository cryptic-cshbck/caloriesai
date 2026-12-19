import SwiftUI
import SwiftData

/// Экран проверки результата ИИ перед сохранением.
/// Пользователь может вручную поправить название, калории, БЖУ и время.
struct AnalyzeReviewView: View {
    @Environment(\.modelContext) private var modelContext

    let viewModel: AddMealViewModel
    let onSaved: () -> Void

    @State private var draft: DraftMeal
    @State private var validationError: String?

    init(draft: DraftMeal, viewModel: AddMealViewModel, onSaved: @escaping () -> Void) {
        self.viewModel = viewModel
        self.onSaved = onSaved
        _draft = State(initialValue: draft)
    }

    var body: some View {
        ZStack {
            AppBackground()

            ScrollView {
                VStack(spacing: 14) {
                    summaryHeader
                    MealFormFields(draft: $draft)
                    saveButton
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationTitle("Проверьте результат")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Готово") {
                    Keyboard.dismiss()
                }
                .font(.system(size: 16, weight: .semibold))
            }
        }
        .alert("Проверьте данные", isPresented: validationAlertBinding) {
            Button("Понятно", role: .cancel) {}
        } message: {
            Text(validationError ?? "")
        }
    }

    private var summaryHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: draft.isDemo ? "flask.fill" : "sparkles")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(draft.isDemo ? Theme.accentPeach : Theme.accentCyan)
                Text(draft.isDemo ? "Демо-результат" : "Результат ИИ")
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
            }

            if let confidence = draft.confidence {
                ConfidenceBadge(confidence: confidence)
            }

            Text(
                draft.isDemo
                    ? "Значения сгенерированы без обращения к ИИ. Проверьте название, калории и БЖУ и при необходимости поправьте их вручную."
                    : "Проверьте название, калории и БЖУ. Если ИИ ошибся с порцией или составом — поправьте значения вручную перед сохранением."
            )
            .font(.system(size: 13, weight: .medium, design: .rounded))
            .foregroundStyle(Theme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(
            cornerRadius: 24,
            padding: 16,
            tint: draft.isDemo ? Theme.accentPeach : Theme.accentCyan
        )
    }

    private var saveButton: some View {
        Button {
            Keyboard.dismiss()
            save()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                Text("Сохранить")
            }
        }
        .buttonStyle(
            AccentButtonStyle(
                gradient: [Theme.accentCyan, Theme.accentViolet],
                cornerRadius: 22,
                height: 54
            )
        )
        .padding(.top, 4)
    }

    private var validationAlertBinding: Binding<Bool> {
        Binding(
            get: { validationError != nil },
            set: { isPresented in
                if !isPresented {
                    validationError = nil
                }
            }
        )
    }

    private func save() {
        if let error = draft.validationError {
            validationError = error
            return
        }
        if viewModel.save(draft, in: modelContext) {
            onSaved()
        } else {
            validationError = viewModel.errorMessage ?? "Не удалось сохранить приём пищи."
            viewModel.errorMessage = nil
        }
    }
}
