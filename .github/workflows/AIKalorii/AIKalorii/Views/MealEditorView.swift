import SwiftUI
import SwiftData

/// Редактирование существующего приёма пищи (открывается по тапу на строку).
struct MealEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let meal: MealEntry
    /// Имя сохраняется отдельно: после удаления записи из SwiftData
    /// обращаться к свойствам самой модели уже нельзя.
    private let originalName: String

    @State private var draft: DraftMeal
    @State private var errorMessage: String?
    @State private var isConfirmingDelete = false

    init(meal: MealEntry) {
        self.meal = meal
        self.originalName = meal.name
        _draft = State(initialValue: DraftMeal(meal: meal))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()

                ScrollView {
                    VStack(spacing: 14) {
                        sourceCard
                        MealFormFields(draft: $draft)

                        Button {
                            Keyboard.dismiss()
                            save()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Сохранить изменения")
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

                        Button(role: .destructive) {
                            isConfirmingDelete = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "trash")
                                Text("Удалить приём пищи")
                            }
                        }
                        .buttonStyle(
                            SecondaryButtonStyle(
                                cornerRadius: 22,
                                height: 48,
                                foreground: Theme.danger
                            )
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("Изменить приём пищи")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Готово") {
                        Keyboard.dismiss()
                    }
                    .font(.system(size: 16, weight: .semibold))
                }
            }
            .alert("Проверьте данные", isPresented: errorAlertBinding) {
                Button("Понятно", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
            .confirmationDialog(
                "Удалить приём пищи?",
                isPresented: $isConfirmingDelete,
                titleVisibility: .visible
            ) {
                Button("Удалить", role: .destructive) {
                    deleteMeal()
                }
                Button("Отмена", role: .cancel) {}
            } message: {
                Text("Запись «\(originalName)» будет удалена с устройства без возможности восстановления.")
            }
        }
        .environment(\.locale, RussianLocale.locale)
        .preferredColorScheme(.dark)
    }

    private var sourceCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: draft.source.iconName)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.accentCyan)
                Text("Источник: \(draft.source.title)")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
            }

            if let confidence = draft.confidence {
                ConfidenceBadge(confidence: confidence)
            }

            if draft.isDemo {
                Text("Запись создана в демо-режиме без обращения к ИИ — проверьте значения перед сохранением.")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 22, padding: 16, tint: Theme.accentCyan)
    }

    private var errorAlertBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    errorMessage = nil
                }
            }
        )
    }

    private func save() {
        if let validationError = draft.validationError {
            errorMessage = validationError
            return
        }

        draft.apply(to: meal)
        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            draft = DraftMeal(meal: meal)
            errorMessage = "Не удалось сохранить изменения: \(error.localizedDescription)"
        }
    }

    private func deleteMeal() {
        modelContext.delete(meal)
        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            errorMessage = "Не удалось удалить запись: \(error.localizedDescription)"
        }
    }
}
