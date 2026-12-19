import SwiftUI
import SwiftData

@main
struct AIKaloriiApp: App {
    @State private var settings = AppSettings()

    var body: some Scene {
        WindowGroup {
            TodayView()
                .environment(settings)
                .environment(\.locale, RussianLocale.locale)
                .preferredColorScheme(.dark)
        }
        .modelContainer(for: MealEntry.self)
    }
}
