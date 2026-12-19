import SwiftUI

/// Общая форма приёма пищи: используется на экране проверки результата ИИ
/// и при редактировании существующей записи.
/// Все поля можно править вручную до сохранения.
struct MealFormFields: View {
    @Binding var draft: DraftMeal

    var body: some View {
        VStack(spacing: 12) {
            nameCard
            caloriesCard
            macrosCard
            dateCard
            if !draft.assumptions.isEmpty {
                assumptionsCard
            }
        }
    }

    // MARK: - Название

    private var nameCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            CardTitle(title: "Название блюда", systemImage: "fork.knife", tint: Theme.accentViolet)
            TextField("Например, салат с курицей", text: $draft.name, axis: .vertical)
                .lineLimit(1...3)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
                .tint(Theme.accentCyan)
                .glassField()
        }
        .glassCard(cornerRadius: 24, padding: 16, tint: Theme.accentViolet)
    }

    // MARK: - Калории

    private var caloriesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            CardTitle(title: "Калории", systemImage: "flame.fill", tint: Theme.accentPeach)

            HStack {
                Spacer(minLength: 0)
                NumberField(
                    unit: "ккал",
                    value: $draft.calories,
                    fractionDigits: 0,
                    step: 10,
                    range: 0...50_000,
                    accent: Theme.accentPeach,
                    fieldWidth: 96
                )
                Spacer(minLength: 0)
            }

            Text("ИИ оценивает порцию приблизительно. Проверьте калорийность и поправьте значение, если знаете точнее.")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .glassCard(cornerRadius: 24, padding: 16, tint: Theme.accentPeach)
    }

    // MARK: - БЖУ

    private var macrosCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            CardTitle(title: "БЖУ, граммы", systemImage: "chart.bar.fill", tint: Theme.accentCyan)

            macroRow(title: "Белки", color: Theme.protein, value: $draft.protein)
            subtleDivider
            macroRow(title: "Жиры", color: Theme.fat, value: $draft.fat)
            subtleDivider
            macroRow(title: "Углеводы", color: Theme.carbs, value: $draft.carbs)
        }
        .glassCard(cornerRadius: 24, padding: 16, tint: Theme.accentCyan)
    }

    private func macroRow(title: String, color: Color, value: Binding<Double>) -> some View {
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
                unit: "г",
                value: value,
                fractionDigits: 1,
                step: 1,
                range: 0...5_000,
                accent: color,
                fieldWidth: 60
            )
        }
    }

    private var subtleDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.08))
            .frame(height: 1)
    }

    // MARK: - Дата и время

    private var dateCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            CardTitle(title: "Дата и время", systemImage: "calendar", tint: Theme.accentCyan)
            HStack {
                DatePicker(
                    "Дата и время",
                    selection: $draft.date,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.compact)
                .labelsHidden()
                .environment(\.locale, RussianLocale.locale)
                .tint(Theme.accentCyan)
                Spacer(minLength: 0)
            }
        }
        .glassCard(cornerRadius: 24, padding: 16, tint: Theme.accentCyan)
    }

    // MARK: - Допущения ИИ

    private var assumptionsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            CardTitle(title: "Допущения ИИ", systemImage: "info.circle.fill", tint: Theme.accentAmber)
            Text(draft.assumptions)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 22, padding: 16, tint: Theme.accentAmber)
    }
}
