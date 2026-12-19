import SwiftUI

/// Переключатель дат: стрелки по дням, быстрые кнопки «Вчера / Сегодня / Завтра»
/// и мгновенный возврат к сегодняшнему дню.
struct DateSwitcherView: View {
    let viewModel: TodayViewModel

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                CircleIconButton(
                    systemName: "chevron.left",
                    accessibilityLabel: "Предыдущий день",
                    size: 38
                ) {
                    viewModel.goToPreviousDay()
                }

                VStack(spacing: 2) {
                    Text(viewModel.headline)
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(viewModel.subtitle)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)

                CircleIconButton(
                    systemName: "chevron.right",
                    accessibilityLabel: "Следующий день",
                    size: 38
                ) {
                    viewModel.goToNextDay()
                }
            }

            HStack(spacing: 8) {
                quickButton(title: "Вчера", offset: -1)
                quickButton(title: "Сегодня", offset: 0)
                quickButton(title: "Завтра", offset: 1)
            }

            if viewModel.selectedOffsetFromToday != 0 && !(-1...1).contains(viewModel.selectedOffsetFromToday) {
                Button {
                    viewModel.goToToday()
                } label: {
                    Label("Вернуться к «Сегодня»", systemImage: "arrow.uturn.backward")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.accentCyan)
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                        .background {
                            Capsule(style: .continuous)
                                .fill(Theme.accentCyan.opacity(0.12))
                                .overlay {
                                    Capsule(style: .continuous)
                                        .strokeBorder(Theme.accentCyan.opacity(0.35), lineWidth: 1)
                                }
                        }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func quickButton(title: String, offset: Int) -> some View {
        let isSelected = viewModel.selectedOffsetFromToday == offset
        return Button {
            viewModel.select(dayOffsetFromToday: offset)
        } label: {
            Text(title)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(isSelected ? Theme.inkOnAccent : Theme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background {
                    Capsule(style: .continuous)
                        .fill(
                            isSelected
                                ? AnyShapeStyle(
                                    LinearGradient(
                                        colors: [Theme.accentCyan, Theme.accentViolet],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                : AnyShapeStyle(Color.white.opacity(0.07))
                        )
                }
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(
                            Color.white.opacity(isSelected ? 0.28 : 0.12),
                            lineWidth: 1
                        )
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
