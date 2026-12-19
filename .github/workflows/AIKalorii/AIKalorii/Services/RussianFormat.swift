import Foundation

enum RussianLocale {
    static let locale = Locale(identifier: "ru_RU")
}

/// Форматирование чисел и дат для русской локали (ru_RU).
enum RussianFormat {
    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = RussianLocale.locale
        calendar.timeZone = .current
        return calendar
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = RussianLocale.locale
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let weekdayDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = RussianLocale.locale
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "d MMMM, EEEE"
        return formatter
    }()

    private static let fullDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = RussianLocale.locale
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "d MMMM yyyy"
        return formatter
    }()

    private static let weekdayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = RussianLocale.locale
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "EEEE"
        return formatter
    }()

    // MARK: - Даты

    static func startOfDay(_ date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    static func addDays(_ days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: date) ?? date
    }

    static func isSameDay(_ lhs: Date, _ rhs: Date) -> Bool {
        calendar.isDate(lhs, inSameDayAs: rhs)
    }

    /// Разница в календарных днях: 0 — сегодня, -1 — вчера, 1 — завтра.
    static func dayOffset(of date: Date, relativeTo reference: Date = Date()) -> Int {
        let from = startOfDay(reference)
        let to = startOfDay(date)
        return calendar.dateComponents([.day], from: from, to: to).day ?? 0
    }

    /// «Сегодня» / «Вчера» / «Завтра» или nil для остальных дат.
    static func relativeDayName(for date: Date, relativeTo reference: Date = Date()) -> String? {
        switch dayOffset(of: date, relativeTo: reference) {
        case 0: return "Сегодня"
        case -1: return "Вчера"
        case 1: return "Завтра"
        default: return nil
        }
    }

    /// «19 декабря, суббота» (первая буква заглавная).
    static func weekdayAndDate(_ date: Date) -> String {
        weekdayDateFormatter.string(from: date).capitalizedFirst
    }

    /// «Суббота».
    static func weekdayName(_ date: Date) -> String {
        weekdayFormatter.string(from: date).capitalizedFirst
    }

    /// «19 декабря 2026».
    static func fullDate(_ date: Date) -> String {
        fullDateFormatter.string(from: date)
    }

    /// «14:05».
    static func time(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }

    // MARK: - Числа

    /// Целое с разделителями разрядов: «2 000».
    static func integer(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.locale = RussianLocale.locale
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        formatter.minimumFractionDigits = 0
        formatter.usesGroupingSeparator = true
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    /// Число для отображения в интерфейсе: «24,5» или «24».
    static func grams(_ value: Double) -> String {
        editableNumber(value, maxFractionDigits: 1)
    }

    /// Число без разделителей разрядов — удобно для полей ввода: «24,5».
    static func editableNumber(_ value: Double, maxFractionDigits: Int = 1) -> String {
        let formatter = NumberFormatter()
        formatter.locale = RussianLocale.locale
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = maxFractionDigits
        formatter.roundingMode = .halfUp
        let safeValue = value.isFinite ? value : 0
        return formatter.string(from: NSNumber(value: safeValue)) ?? String(safeValue)
    }

    /// Разбирает число, введённое пользователем: принимает «24,5», «24.5», «2 000».
    static func parseNumber(_ text: String) -> Double? {
        let normalized = text
            .replacingOccurrences(of: "\u{00A0}", with: "")
            .replacingOccurrences(of: "\u{202F}", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return nil }
        guard let value = Double(normalized), value.isFinite else { return nil }
        return value
    }
}

extension String {
    /// Делает первую букву заглавной, не меняя остальные.
    var capitalizedFirst: String {
        guard let first else { return self }
        return String(first).uppercased() + String(dropFirst())
    }
}
