import Foundation

/// Ce fel de zi e o anumita data, dupa structura anului universitar.
enum DayStatus: Equatable {
    case teaching(week: Int)          // zi cu ore, saptamana `week` din semestru
    case holiday(String)              // zi libera legala
    case vacation                     // vacanta de iarna
    case session                      // sesiune
    case retake                       // restante
    case weekend
    case outside                      // in afara semestrului

    var week: Int? {
        if case .teaching(let w) = self { return w }
        return nil
    }

    var message: String {
        switch self {
        case .teaching: return ""
        case .holiday(let name): return "Zi liberă – \(name)"
        case .vacation: return "Vacanță"
        case .session: return "Sesiune de examene"
        case .retake: return "Sesiune de restanțe"
        case .weekend: return "Weekend"
        case .outside: return "În afara semestrului"
        }
    }
}

enum Cal {
    static let tz = TimeZone(identifier: "Europe/Bucharest")!

    static var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = tz
        c.firstWeekday = 2
        c.locale = Locale(identifier: "ro_RO")
        return c
    }()

    private static let isoDay: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = tz
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func parse(_ s: String) -> Date? { isoDay.date(from: s) }
    static func iso(_ d: Date) -> String { isoDay.string(from: d) }

    static func startOfDay(_ d: Date) -> Date { calendar.startOfDay(for: d) }

    /// 0 = luni ... 6 = duminica
    static func weekdayIndex(_ d: Date) -> Int {
        (calendar.component(.weekday, from: d) + 5) % 7
    }

    static func monday(of d: Date) -> Date {
        let day = startOfDay(d)
        return calendar.date(byAdding: .day, value: -weekdayIndex(day), to: day)!
    }

    static func add(days: Int, to d: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: d)!
    }

    static func inRange(_ d: Date, _ range: [String]?) -> Bool {
        guard let range, range.count == 2,
              let a = parse(range[0]), let b = parse(range[1]) else { return false }
        let day = startOfDay(d)
        return day >= a && day <= b
    }

    static func status(of date: Date, in cal: AcademicCalendar) -> DayStatus {
        let day = startOfDay(date)
        let iso = Cal.iso(day)
        if let h = cal.holidays?.first(where: { $0.first == iso }) {
            return .holiday(h.count > 1 ? h[1] : "")
        }
        if weekdayIndex(day) >= 5 { return .weekend }
        let mon = monday(of: day)
        if let w = cal.weeks.first(where: { parse($0.monday) == mon }) {
            return .teaching(week: w.number)
        }
        if inRange(day, cal.vacation) { return .vacation }
        if inRange(day, cal.session) { return .session }
        if inRange(day, cal.retake) { return .retake }
        return .outside
    }

    /// Prima zi lucratoare >= data (sau data insasi daca e zi lucratoare).
    static func nextWeekday(from d: Date) -> Date {
        var day = startOfDay(d)
        while weekdayIndex(day) >= 5 { day = add(days: 1, to: day) }
        return day
    }

    static let dayTitle: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ro_RO")
        f.timeZone = tz
        f.dateFormat = "EEEE, d MMMM"
        return f
    }()

    static let dayMonth: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ro_RO")
        f.timeZone = tz
        f.dateFormat = "d MMMM"
        return f
    }()

    static let relative: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: "ro_RO")
        f.unitsStyle = .full
        return f
    }()

    static let shortDate: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ro_RO")
        f.timeZone = tz
        f.dateFormat = "d MMM"
        return f
    }()

    static let dateTime: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ro_RO")
        f.timeZone = tz
        f.dateFormat = "d MMM yyyy, HH:mm"
        return f
    }()

    static func parseISODateTime(_ s: String?) -> Date? {
        guard let s else { return nil }
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = f.date(from: s) { return d }
        f.formatOptions = [.withInternetDateTime]
        return f.date(from: s)
    }
}

extension Entry {
    /// Ora are loc in saptamana `week`?
    func occurs(inWeek week: Int) -> Bool {
        if let w, !w.isEmpty, !w.contains(week) { return false }
        switch p {
        case "odd": return week % 2 == 1
        case "even": return week % 2 == 0
        default: return true
        }
    }

    func applies(to semigroup: Int?) -> Bool {
        guard let semigroup, let sg, !sg.isEmpty else { return true }
        return sg.contains(semigroup)
    }

    var parityText: String? {
        switch p {
        case "odd": return "săpt. impară"
        case "even": return "săpt. pară"
        default: return nil
        }
    }

    var weeksText: String? {
        guard let w, !w.isEmpty else { return nil }
        let sorted = w.sorted()
        let contiguous = zip(sorted, sorted.dropFirst()).allSatisfy { $1 == $0 + 1 }
        if contiguous, sorted.count > 2 { return "săpt. \(sorted.first!)–\(sorted.last!)" }
        return "săpt. " + sorted.map(String.init).joined(separator: ", ")
    }
}
