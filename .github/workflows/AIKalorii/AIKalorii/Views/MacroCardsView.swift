import SwiftUI

/// Три карточки БЖУ: белки, жиры, углеводы — граммы и прогресс к цели.
struct MacroCardsView: View {
    let totals: DayTotals
    let goals: DailyGoals

    var body: some View {
        HStack(spacing: 10) {
            MacroCardView(
                title: "Белки",
                icon: "bolt.fill",
                value: totals.protein,
                goal: goals.protein,
                color: Theme.protein
            )
            MacroCardView(
                title: "Жиры",
                icon: "drop.fill",
                value: totals.fat,
                goal: goals.fat,
                color: Theme.fat
            )
            MacroCardView(
                title: "Углеводы",
                icon: "leaf.fill",
                value: totals.carbs,
                goal: goals.carbs,
                color: Theme.carbs
            )
        }
    }
}

struct MacroCardView: View {
    let title: String
    let icon: String
    let value: Double
    let goal: Double
    let color: Color

    private var progress: Double {
        guard goal > 0 else { return 0 }
        return min(max(value / goal, 0), 1)
    }

    private var isOver: Bool {
        goal > 0 && value > goal
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(color)
                Text(title)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(RussianFormat.grams(value))
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                Text("г")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textTertiary)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.08))
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [color.opacity(0.7), color],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(geometry.size.width * progress, progress > 0 ? 6 : 0))
                        .animation(.easeOut(duration: 0.5), value: progress)
                }
            }
            .frame(height: 6)

            Text("из \(RussianFormat.grams(goal)) г")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(isOver ? Theme.accentRose : Theme.textTertiary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.12), Color.white.opacity(0.03)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [color.opacity(0.45), Color.white.opacity(0.08)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
                .shadow(color: Color.black.opacity(0.22), radius: 12, x: 0, y: 8)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            Text("\(title): \(RussianFormat.grams(value)) из \(RussianFormat.grams(goal)) граммов")
        )
    }
}
