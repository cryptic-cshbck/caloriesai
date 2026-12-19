import SwiftUI

/// Строка приёма пищи: название, время, ккал и БЖУ.
struct MealRowView: View {
    let meal: MealEntry

    private var sourceColor: Color {
        switch meal.source {
        case .demo: return Theme.accentPeach
        case .manual: return Theme.accentViolet
        case .aiText, .aiPhoto, .aiMixed: return Theme.accentCyan
        }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                Circle()
                    .fill(sourceColor.opacity(0.16))
                    .frame(width: 42, height: 42)
                    .overlay {
                        Circle().strokeBorder(sourceColor.opacity(0.30), lineWidth: 1)
                    }
                Image(systemName: meal.source.iconName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(sourceColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(meal.name)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 5) {
                    Image(systemName: "clock")
                        .font(.system(size: 10, weight: .semibold))
                    Text(RussianFormat.time(meal.date))
                    Text("·")
                    Text(meal.source.title)
                        .foregroundStyle(sourceColor.opacity(0.95))
                }
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)

                Text("Б \(RussianFormat.grams(meal.protein)) · Ж \(RussianFormat.grams(meal.fat)) · У \(RussianFormat.grams(meal.carbs))")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 2) {
                Text(RussianFormat.integer(meal.calories))
                    .font(.system(size: 19, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Text("ккал")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textTertiary)
            }
            .frame(minWidth: 46, alignment: .trailing)

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Theme.textTertiary.opacity(0.7))
        }
        .glassCard(cornerRadius: 22, padding: 14, tint: sourceColor)
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// Пустое состояние списка приёмов пищи.
struct EmptyMealsView: View {
    let isToday: Bool

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Theme.accentViolet.opacity(0.16))
                    .frame(width: 56, height: 56)
                    .overlay {
                        Circle().strokeBorder(Theme.accentViolet.opacity(0.30), lineWidth: 1)
                    }
                Image(systemName: "fork.knife")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(Theme.accentViolet)
            }

            Text("Пока ничего нет")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)

            Text(
                isToday
                    ? "Нажмите «Сфоткать еду» или «Описать текстом» внизу — ИИ оценит калории и БЖУ."
                    : "За этот день приёмов пищи нет. Добавьте запись кнопками внизу или выберите другой день."
            )
            .font(.system(size: 13, weight: .medium, design: .rounded))
            .foregroundStyle(Theme.textSecondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .glassCard(cornerRadius: 24, padding: 18, tint: Theme.accentViolet)
    }
}
