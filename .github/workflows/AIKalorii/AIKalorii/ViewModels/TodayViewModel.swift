import Foundation
import Observation

/// Состояние экрана «Сегодня»: выбранный день и навигация по датам.
@MainActor
@Observable
final class TodayViewModel {
    var selectedDate: Date

    init(selectedDate: Date = Date()) {
        self.selectedDate = RussianFormat.startOfDay(selectedDate)
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = RussianLocale.locale
        calendar.timeZone = .current
        return calendar
    }

    var today: Date {
        RussianFormat.startOfDay(Date())
    }

    var isToday: Bool {
        RussianFormat.isSameDay(selectedDate, today)
    }

    /// Смещение выбранного дня относительно сегодняшнего: -1, 0, 1 и т.д.
    var selectedOffsetFromToday: Int {
        RussianFormat.dayOffset(of: selectedDate, relativeTo: Date())
    }

    /// Заголовок: «Сегодня» / «Вчера» / «Завтра» или название дня недели.
    var headline: String {
        if let relative = RussianFormat.relativeDayName(for: selectedDate) {
            return relative
        }
        return RussianFormat.weekdayName(selectedDate)
    }

    /// Подзаголовок с датой.
    var subtitle: String {
        if RussianFormat.relativeDayName(for: selectedDate) != nil {
            return RussianFormat.weekdayAndDate(selectedDate)
        }
        return RussianFormat.fullDate(selectedDate)
    }

    func goToPreviousDay() {
        selectedDate = RussianFormat.startOfDay(RussianFormat.addDays(-1, to: selectedDate))
    }

    func goToNextDay() {
        selectedDate = RussianFormat.startOfDay(RussianFormat.addDays(1, to: selectedDate))
    }

    func goToToday() {
        selectedDate = RussianFormat.startOfDay(Date())
    }

    /// Быстрый переход: -1 — вчера, 0 — сегодня, 1 — завтра.
    func select(dayOffsetFromToday offset: Int) {
        selectedDate = RussianFormat.startOfDay(RussianFormat.addDays(offset, to: Date()))
    }

    /// Время по умолчанию для нового приёма пищи:
    /// для сегодняшнего дня — текущий момент, для другого дня — текущее время в выбранном дне.
    func defaultDateForNewMeal(now: Date = Date()) -> Date {
        if RussianFormat.isSameDay(selectedDate, now) {
            return now
        }
        let components = calendar.dateComponents([.hour, .minute], from: now)
        return calendar.date(
            bySettingHour: components.hour ?? 12,
            minute: components.minute ?? 0,
            second: 0,
            of: selectedDate
        ) ?? selectedDate
    }
}
