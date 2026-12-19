import Foundation
import SwiftUI

/// Числовое поле с кнопками «−» и «+». Принимает ввод с запятой и точкой.
struct NumberField: View {
    let unit: String
    @Binding var value: Double
    var fractionDigits: Int = 1
    var step: Double = 1
    var range: ClosedRange<Double> = 0...100_000
    var accent: Color = Theme.accentCyan
    var fieldWidth: CGFloat = 68

    @State private var text: String = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 6) {
            stepButton(
                systemName: "minus",
                enabled: value > range.lowerBound,
                label: "Уменьшить"
            ) {
                adjust(by: -step)
            }

            TextField("0", text: $text)
                .keyboardType(fractionDigits == 0 ? .numberPad : .decimalPad)
                .multilineTextAlignment(.center)
                .font(.system(size: 21, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Theme.textPrimary)
                .frame(width: fieldWidth)
                .focused($isFocused)
                .onChange(of: text) { _, newValue in
                    if let parsed = RussianFormat.parseNumber(newValue) {
                        let clamped = round(clamp(parsed))
                        if abs(clamped - value) > 0.0001 {
                            value = clamped
                        }
                    }
                }
                .onChange(of: isFocused) { _, focused in
                    if focused {
                        text = RussianFormat.editableNumber(value, maxFractionDigits: fractionDigits)
                    } else {
                        commit()
                    }
                }
                .onChange(of: value) { _, newValue in
                    if !isFocused {
                        text = RussianFormat.editableNumber(newValue, maxFractionDigits: fractionDigits)
                    }
                }

            if !unit.isEmpty {
                Text(unit)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textTertiary)
                    .lineLimit(1)
                    .padding(.trailing, 2)
            }

            stepButton(
                systemName: "plus",
                enabled: value < range.upperBound,
                label: "Увеличить"
            ) {
                adjust(by: step)
            }
        }
        .onAppear {
            text = RussianFormat.editableNumber(value, maxFractionDigits: fractionDigits)
        }
    }

    private func stepButton(
        systemName: String,
        enabled: Bool,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(enabled ? accent : Theme.textTertiary.opacity(0.45))
                .frame(width: 34, height: 34)
                .background {
                    Circle()
                        .fill(Color.white.opacity(0.09))
                        .overlay {
                            Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                        }
                }
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(Text(label))
    }

    private func clamp(_ raw: Double) -> Double {
        min(max(raw, range.lowerBound), range.upperBound)
    }

    private func round(_ raw: Double) -> Double {
        if fractionDigits <= 0 {
            return raw.rounded()
        }
        let factor = pow(10.0, Double(fractionDigits))
        return (raw * factor).rounded() / factor
    }

    private func commit() {
        let parsed = RussianFormat.parseNumber(text) ?? value
        let rounded = round(clamp(parsed))
        value = rounded
        text = RussianFormat.editableNumber(rounded, maxFractionDigits: fractionDigits)
    }

    private func adjust(by delta: Double) {
        let rounded = round(clamp(value + delta))
        value = rounded
        text = RussianFormat.editableNumber(rounded, maxFractionDigits: fractionDigits)
    }
}
