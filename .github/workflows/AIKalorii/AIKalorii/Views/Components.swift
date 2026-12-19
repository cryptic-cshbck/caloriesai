import SwiftUI
import UIKit

// MARK: - Стеклянная карточка

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 24
    var padding: CGFloat = 16
    var tint: Color = Theme.accentCyan

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.14), Color.white.opacity(0.035)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.36), Color.white.opacity(0.06), tint.opacity(0.18)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    }
                    .shadow(color: Color.black.opacity(0.30), radius: 18, x: 0, y: 10)
            }
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 24, padding: CGFloat = 16, tint: Color = Theme.accentCyan) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, padding: padding, tint: tint))
    }

    /// Строка списка с прозрачным фоном, без разделителя и с собственными отступами.
    func listRowPlain(top: CGFloat = 0, bottom: CGFloat = 12, horizontal: CGFloat = 16) -> some View {
        self
            .listRowInsets(EdgeInsets(top: top, leading: horizontal, bottom: bottom, trailing: horizontal))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }

    /// Строка списка, оформленная как стеклянная карточка.
    func listRowGlass(
        top: CGFloat = 0,
        bottom: CGFloat = 12,
        horizontal: CGFloat = 16,
        cornerRadius: CGFloat = 24,
        padding: CGFloat = 16,
        tint: Color = Theme.accentCyan
    ) -> some View {
        self
            .glassCard(cornerRadius: cornerRadius, padding: padding, tint: tint)
            .listRowPlain(top: top, bottom: bottom, horizontal: horizontal)
    }
}

// MARK: - Кнопки

/// Основная акцентная кнопка с градиентом.
struct AccentButtonStyle: ButtonStyle {
    var gradient: [Color] = [Theme.accentCyan, Theme.accentViolet]
    var cornerRadius: CGFloat = 22
    var height: CGFloat = 54

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold, design: .rounded))
            .foregroundStyle(Theme.inkOnAccent)
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: gradient,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.38), lineWidth: 1)
                    }
                    .shadow(color: (gradient.first ?? Theme.accentCyan).opacity(0.35), radius: 14, x: 0, y: 8)
            }
            .opacity(configuration.isPressed ? 0.86 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Второстепенная «стеклянная» кнопка.
struct SecondaryButtonStyle: ButtonStyle {
    var cornerRadius: CGFloat = 22
    var height: CGFloat = 50
    var foreground: Color = Theme.textPrimary

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundStyle(foreground)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(Color.white.opacity(0.07))
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.20), lineWidth: 1)
                    }
            }
            .opacity(configuration.isPressed ? 0.78 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Круглая стеклянная кнопка с иконкой (шестерёнка, стрелки, «×»).
struct CircleIconButton: View {
    let systemName: String
    let accessibilityLabel: String
    var size: CGFloat = 40
    var tint: Color = Theme.textPrimary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size * 0.40, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .background {
                    Circle()
                        .fill(.ultraThinMaterial)
                        .overlay {
                            Circle().fill(Color.white.opacity(0.07))
                        }
                        .overlay {
                            Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                        }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(accessibilityLabel))
    }
}

// MARK: - Мелкие элементы

/// Бейдж уверенности ИИ: «Уверенность: средняя».
struct ConfidenceBadge: View {
    let confidence: Confidence

    private var color: Color {
        switch confidence {
        case .low: return Theme.accentAmber
        case .medium: return Theme.accentCyan
        case .high: return Theme.accentGreen
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
                .shadow(color: color.opacity(0.8), radius: 4)
            Text("Уверенность: \(confidence.rawValue)")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background {
            Capsule(style: .continuous)
                .fill(color.opacity(0.14))
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(color.opacity(0.35), lineWidth: 1)
                }
        }
    }
}

/// Заголовок секции внутри стеклянной карточки.
struct CardTitle: View {
    let title: String
    var systemImage: String?
    var tint: Color = Theme.textSecondary

    var body: some View {
        HStack(spacing: 7) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(tint)
            }
            Text(title)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
        }
    }
}

/// Поле ввода в стеклянном стиле.
struct GlassTextFieldModifier: ViewModifier {
    var cornerRadius: CGFloat = 16
    var padding: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, padding)
            .padding(.vertical, padding - 2)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.black.opacity(0.22))
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
                    }
            }
    }
}

extension View {
    func glassField(cornerRadius: CGFloat = 16, padding: CGFloat = 14) -> some View {
        modifier(GlassTextFieldModifier(cornerRadius: cornerRadius, padding: padding))
    }
}

// MARK: - Клавиатура

@MainActor
enum Keyboard {
    static func dismiss() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }
}
