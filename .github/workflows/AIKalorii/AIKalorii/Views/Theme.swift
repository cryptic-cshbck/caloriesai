import SwiftUI

/// Палитра «Liquid Dusk»: тёмное ночное небо, авроральные акценты и жидкое стекло.
enum Theme {
    static func rgb(_ red: Int, _ green: Int, _ blue: Int, opacity: Double = 1) -> Color {
        Color(
            .sRGB,
            red: Double(red) / 255.0,
            green: Double(green) / 255.0,
            blue: Double(blue) / 255.0,
            opacity: opacity
        )
    }

    // Фон
    static let bgTop = rgb(10, 17, 38)          // #0a1126
    static let bgMid = rgb(18, 28, 63)          // #121c3f
    static let bgViolet = rgb(39, 33, 85)       // #272155
    static let bgWarm = rgb(59, 38, 72)         // #3b2648

    // Акценты
    static let accentCyan = rgb(96, 205, 255)   // #60cdff
    static let accentViolet = rgb(150, 130, 255) // #9682ff
    static let accentPeach = rgb(255, 164, 140) // #ffa48c
    static let accentRose = rgb(255, 127, 168)  // #ff7fa8
    static let accentGreen = rgb(120, 232, 176)
    static let accentAmber = rgb(255, 206, 112)

    // Текст
    static let textPrimary = Color(red: 0.93, green: 0.95, blue: 1.0)
    static let textSecondary = Color(red: 0.72, green: 0.78, blue: 0.92)
    static let textTertiary = Color(red: 0.55, green: 0.62, blue: 0.80)
    static let inkOnAccent = rgb(10, 15, 35)

    // Семантика
    static let protein = accentCyan
    static let fat = accentPeach
    static let carbs = accentViolet
    static let success = accentGreen
    static let warning = accentAmber
    static let danger = rgb(255, 110, 140)

    static let accentGradient = LinearGradient(
        colors: [accentCyan, accentViolet],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let warmGradient = LinearGradient(
        colors: [accentViolet, accentRose],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

/// Фон приложения: градиент ночного неба с размытыми авроральными пятнами.
struct AppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Theme.bgTop, Theme.bgMid, Theme.bgViolet.opacity(0.9), Theme.bgWarm.opacity(0.92)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(Theme.accentCyan.opacity(0.22))
                .frame(width: 320, height: 320)
                .blur(radius: 100)
                .offset(x: -140, y: -290)
            Circle()
                .fill(Theme.accentViolet.opacity(0.30))
                .frame(width: 360, height: 360)
                .blur(radius: 110)
                .offset(x: 160, y: -70)
            Circle()
                .fill(Theme.accentRose.opacity(0.16))
                .frame(width: 320, height: 320)
                .blur(radius: 120)
                .offset(x: -120, y: 330)
            Circle()
                .fill(Theme.accentPeach.opacity(0.10))
                .frame(width: 280, height: 280)
                .blur(radius: 110)
                .offset(x: 150, y: 380)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}
