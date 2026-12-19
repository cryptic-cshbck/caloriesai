import SwiftUI

/// Лист настроек: цели по КБЖУ, параметры ИИ, проверка подключения и приватность.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    private let settings: AppSettings
    @State private var viewModel: SettingsViewModel
    @State private var showAPIKey = false
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case baseURL
        case model
    }

    init(settings: AppSettings) {
        self.settings = settings
        _viewModel = State(initialValue: SettingsViewModel(settings: settings))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        goalsSection
                        aiSection
                        privacySection
                        saveButton
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("Настройки")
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
                        focusedField = nil
                        Keyboard.dismiss()
                    }
                    .font(.system(size: 16, weight: .semibold))
                }
            }
        }
        .environment(\.locale, RussianLocale.locale)
        .preferredColorScheme(.dark)
        .alert("Проверьте настройки", isPresented: errorAlertBinding) {
            Button("Понятно", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    // MARK: - Цели на день

    private var goalsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            CardTitle(title: "Цель на день", systemImage: "target", tint: Theme.accentPeach)

            goalRow(
                title: "Калории",
                color: Theme.accentPeach,
                unit: "ккал",
                value: caloriesBinding,
                step: 50,
                range: 500...15_000,
                fieldWidth: 72
            )
            subtleDivider
            goalRow(
                title: "Белки",
                color: Theme.protein,
                unit: "г",
                value: proteinBinding,
                step: 1,
                range: 0...1_000,
                fieldWidth: 60
            )
            subtleDivider
            goalRow(
                title: "Жиры",
                color: Theme.fat,
                unit: "г",
                value: fatBinding,
                step: 1,
                range: 0...1_000,
                fieldWidth: 60
            )
            subtleDivider
            goalRow(
                title: "Углеводы",
                color: Theme.carbs,
                unit: "г",
                value: carbsBinding,
                step: 1,
                range: 0...1_500,
                fieldWidth: 60
            )

            Text("Цели можно менять в любой момент — прогресс за выбранный день пересчитается автоматически.")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .glassCard(cornerRadius: 24, padding: 16, tint: Theme.accentPeach)
    }

    private func goalRow(
        title: String,
        color: Color,
        unit: String,
        value: Binding<Double>,
        step: Double,
        range: ClosedRange<Double>,
        fieldWidth: CGFloat
    ) -> some View {
        HStack(spacing: 8) {
            HStack(spacing: 7) {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                    .shadow(color: color.opacity(0.7), radius: 3)
                Text(title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
            }
            Spacer(minLength: 4)
            NumberField(
                unit: unit,
                value: value,
                fractionDigits: 0,
                step: step,
                range: range,
                accent: color,
                fieldWidth: fieldWidth
            )
        }
    }

    private var subtleDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.08))
            .frame(height: 1)
    }

    private var caloriesBinding: Binding<Double> {
        Binding(
            get: { Double(viewModel.goals.calories) },
            set: { viewModel.goals.calories = Int($0.rounded()) }
        )
    }

    private var proteinBinding: Binding<Double> {
        Binding(
            get: { viewModel.goals.protein },
            set: { viewModel.goals.protein = $0 }
        )
    }

    private var fatBinding: Binding<Double> {
        Binding(
            get: { viewModel.goals.fat },
            set: { viewModel.goals.fat = $0 }
        )
    }

    private var carbsBinding: Binding<Double> {
        Binding(
            get: { viewModel.goals.carbs },
            set: { viewModel.goals.carbs = $0 }
        )
    }

    // MARK: - Настройки ИИ

    private var aiSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            CardTitle(title: "ИИ для распознавания", systemImage: "sparkles", tint: Theme.accentCyan)

            VStack(alignment: .leading, spacing: 6) {
                fieldLabel("API Base URL")
                TextField("https://api.openai.com/v1", text: $viewModel.baseURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .keyboardType(.URL)
                    .font(.system(size: 15, weight: .medium, design: .monospaced))
                    .foregroundStyle(Theme.textPrimary)
                    .tint(Theme.accentCyan)
                    .focused($focusedField, equals: .baseURL)
                    .glassField()
                    .submitLabel(.done)
                    .onSubmit {
                        focusedField = nil
                    }
                Text("По умолчанию https://api.openai.com/v1. Запрос отправляется на {Base URL}/chat/completions, проверка подключения — на {Base URL}/models.")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 6) {
                fieldLabel("Название модели")
                TextField("gpt-4o-mini", text: $viewModel.model)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .font(.system(size: 15, weight: .medium, design: .monospaced))
                    .foregroundStyle(Theme.textPrimary)
                    .tint(Theme.accentCyan)
                    .focused($focusedField, equals: .model)
                    .glassField()
                    .submitLabel(.done)
                    .onSubmit {
                        focusedField = nil
                    }
                Text("Подойдёт любая Vision-модель: gpt-4o-mini, gpt-4o, gpt-4.1-mini или совместимый аналог.")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 6) {
                fieldLabel("API Key")
                HStack(spacing: 6) {
                    Group {
                        if showAPIKey {
                            TextField("sk-…", text: $viewModel.apiKey)
                        } else {
                            SecureField("sk-…", text: $viewModel.apiKey)
                        }
                    }
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .font(.system(size: 15, weight: .medium, design: .monospaced))
                    .foregroundStyle(Theme.textPrimary)
                    .tint(Theme.accentCyan)

                    Button {
                        showAPIKey.toggle()
                    } label: {
                        Image(systemName: showAPIKey ? "eye.slash.fill" : "eye.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.textSecondary)
                            .frame(width: 34, height: 34)
                            .background {
                                Circle().fill(Color.white.opacity(0.07))
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(showAPIKey ? "Скрыть API-ключ" : "Показать API-ключ"))
                }
                .glassField(cornerRadius: 16, padding: 10)

                Text(
                    viewModel.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? "Ключ не задан — доступен только демо-режим «Тест без API»."
                        : "Ключ хранится в связке ключей (Keychain) только на этом устройстве."
                )
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(
                    viewModel.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? Theme.accentAmber
                        : Theme.textTertiary
                )
                .fixedSize(horizontal: false, vertical: true)
            }

            testConnectionButton
            connectionStatusView
        }
        .glassCard(cornerRadius: 24, padding: 16, tint: Theme.accentCyan)
    }

    private func fieldLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(Theme.textSecondary)
    }

    private var testConnectionButton: some View {
        Button {
            focusedField = nil
            Keyboard.dismiss()
            Task {
                await viewModel.testConnection()
            }
        } label: {
            HStack(spacing: 8) {
                if viewModel.isTestingConnection {
                    ProgressView()
                        .controlSize(.small)
                        .tint(Theme.accentCyan)
                    Text("Проверяем подключение…")
                } else {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                    Text("Проверить подключение")
                }
            }
        }
        .buttonStyle(
            SecondaryButtonStyle(
                cornerRadius: 18,
                height: 48,
                foreground: Theme.accentCyan
            )
        )
        .disabled(viewModel.isTestingConnection)
        .padding(.top, 2)
    }

    @ViewBuilder
    private var connectionStatusView: some View {
        switch viewModel.connectionState {
        case .idle:
            EmptyView()
        case let .success(message):
            statusBanner(message: message, color: Theme.success, icon: "checkmark.circle.fill")
        case let .warning(message):
            statusBanner(message: message, color: Theme.warning, icon: "exclamationmark.triangle.fill")
        case let .failure(message):
            statusBanner(message: message, color: Theme.danger, icon: "xmark.octagon.fill")
        }
    }

    private func statusBanner(message: String, color: Color, icon: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(color)
                .padding(.top, 1)
            Text(message)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(color.opacity(0.12))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(color.opacity(0.35), lineWidth: 1)
                }
        }
    }

    // MARK: - Приватность

    private var privacySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            CardTitle(title: "Приватность и разрешения", systemImage: "lock.shield.fill", tint: Theme.accentGreen)

            privacyRow(
                icon: "camera.fill",
                color: Theme.accentCyan,
                title: "Камера",
                text: "Доступ к камере используется только для съёмки блюда. Системное описание разрешения: «Камера используется, чтобы сфотографировать блюдо и оценить его калорийность с помощью ИИ»."
            )
            privacyRow(
                icon: "photo.on.rectangle.angled",
                color: Theme.accentViolet,
                title: "Галерея",
                text: "Доступ к фото — только для выбора изображения блюда. Системное описание разрешения: «Доступ к галерее нужен, чтобы выбрать фотографию блюда для оценки калорийности с помощью ИИ»."
            )
            privacyRow(
                icon: "internaldrive.fill",
                color: Theme.accentPeach,
                title: "Только локально",
                text: "Дневник, цели и настройки хранятся на устройстве (SwiftData и UserDefaults). Без iCloud, рекламы и аналитики."
            )
            privacyRow(
                icon: "key.fill",
                color: Theme.accentGreen,
                title: "API-ключ и запросы",
                text: "Ключ хранится в Keychain устройства и не вшит в приложение. Фото и текст отправляются только на указанный вами Base URL и только при нажатии «Распознать с ИИ»."
            )
        }
        .glassCard(cornerRadius: 24, padding: 16, tint: Theme.accentGreen)
    }

    private func privacyRow(icon: String, color: Color, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.16))
                    .frame(width: 30, height: 30)
                    .overlay {
                        Circle().strokeBorder(color.opacity(0.28), lineWidth: 1)
                    }
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Text(text)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Сохранение

    private var saveButton: some View {
        Button {
            focusedField = nil
            Keyboard.dismiss()
            if viewModel.save(into: settings) {
                dismiss()
            }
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
        .padding(.top, 2)
    }

    private var errorAlertBinding: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    viewModel.errorMessage = nil
                }
            }
        )
    }
}
