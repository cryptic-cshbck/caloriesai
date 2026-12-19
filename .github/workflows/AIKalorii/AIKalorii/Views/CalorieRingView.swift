import SwiftUI

/// Кольцо калорий за день: съедено / цель / осталось.
struct CalorieRingView: View {
    let totals: DayTotals
    let goals: DailyGoals

    private var consumed: Int { totals.calories }
    private var goal: Int { max(goals.calories, 1) }
    private var remaining: Int { goal - consumed }
    private var isOver: Bool { consumed > goal }
    private var isReached: Bool { consumed == goal && consumed > 0 }
    private var progress: Double {
        min(max(Double(consumed) / Double(goal), 0), 1)
    }
    private var percent: Int {
        Int((Double(consumed) / Double(goal) * 100).rounded())
    }

    private var ringColors: [Color] {
        if isOver {
            return [Theme.accentPeach, Theme.accentRose, Theme.accentRose]
        }
        return [Theme.accentCyan, Theme.accentViolet, Theme.accentRose, Theme.accentCyan]
    }

    private var centerCaption: String {
        if isOver { return "Перебор" }
        if isReached { return "Цель достигнута" }
        return "Осталось"
    }

    private var centerValue: String {
        if isOver { return "+\(RussianFormat.integer(consumed - goal))" }
        if isReached { return RussianFormat.integer(consumed) }
        return RussianFormat.integer(max(remaining, 0))
    }

    private var centerUnit: String {
        if isOver { return "ккал сверх цели" }
        if isReached { return "из \(RussianFormat.integer(goal)) ккал" }
        return "из \(RussianFormat.integer(goal)) ккал"
    }

    private var accent: Color {
        isOver ? Theme.accentRose : Theme.accentCyan
    }

    private var accessibilityDescription: String {
        let tail = isOver
            ? "Перебор \(consumed - goal) килокалорий."
            : "Осталось \(max(remaining, 0)) килокалорий."
        return "Съедено \(consumed) килокалорий из \(goal). " + tail
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                CardTitle(title: "Калории за день", systemImage: "flame.fill", tint: Theme.accentPeach)
                Spacer()
                Text("\(percent)%")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background {
                        Capsule(style: .continuous)
                            .fill(accent.opacity(0.14))
                    }
            }

            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.07), style: StrokeStyle(lineWidth: 20, lineCap: .round))
                Circle()
                    .stroke(accent.opacity(0.10), lineWidth: 34)
                    .blur(radius: 8)
                Circle()
                    .trim(from: 0, to: max(0, min(progress, 1)))
                    .stroke(
                        AngularGradient(
                            gradient: Gradient(colors: ringColors),
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 20, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .shadow(color: accent.opacity(0.45), radius: 10, x: 0, y: 0)
                    .animation(.easeOut(duration: 0.55), value: progress)

                VStack(spacing: 2) {
                    Text(centerCaption)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)
                    Text(centerValue)
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                        .contentTransition(.numericText())
                    Text(centerUnit)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.textTertiary)
                }
                .frame(maxWidth: 160)
            }
            .frame(width: 212, height: 212)
            .padding(.vertical, 2)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(accessibilityDescription))

            HStack(spacing: 0) {
                stat(title: "Съедено", value: RussianFormat.integer(consumed), tint: Theme.accentCyan)
                statDivider
                stat(title: "Цель", value: RussianFormat.integer(goal), tint: Theme.accentViolet)
                statDivider
                stat(
                    title: isOver ? "Перебор" : "Осталось",
                    value: RussianFormat.integer(isOver ? consumed - goal : max(remaining, 0)),
                    tint: isOver ? Theme.accentRose : Theme.accentPeach
                )
            }
        }
    }

    private func stat(title: String, value: String, tint: Color) -> some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.textSecondary)
            Text(value)
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .frame(maxWidth: .infinity)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.12))
            .frame(width: 1, height: 26)
    }
}
