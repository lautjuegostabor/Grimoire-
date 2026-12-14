import Foundation

struct CalendarYearReading: Sendable {
    let daysWithEvents: Set<Date>
    let next: HelloEventReading
    static let empty = Self(daysWithEvents: [], next: .empty)
}

/// Count Gregorian local calendar days instead of seconds (including today).
struct CalendarYearPolicy {
    let calendar: Calendar
    let today: Date
    let weekStart: Date
    let days: [Date]
    let year: Int
    let month: Int
    let elapsed: Int
    let total: Int
    let monthDay: Int
    let monthLength: Int

    init(at date: Date, timeZone: TimeZone = .autoupdatingCurrent) {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = timeZone
        c.firstWeekday = 2
        c.minimumDaysInFirstWeek = 4
        calendar = c
        let day = c.startOfDay(for: date)
        today = day
        let start = c.dateInterval(of: .weekOfYear, for: day)?.start ?? day
        weekStart = start
        days = (0..<14).compactMap { c.date(byAdding: .day, value: $0, to: start) }
        year = c.component(.year, from: day)
        month = c.component(.month, from: day)
        monthDay = c.component(.day, from: day)
        monthLength = c.range(of: .day, in: .month, for: day)?.count ?? 31
        elapsed = c.ordinality(of: .day, in: .year, for: day) ?? 1
        total = c.dateInterval(of: .year, for: day).flatMap { c.dateComponents([.day], from: $0.start, to: $0.end).day } ?? 365
    }
    var percent: Double { Double(elapsed) / Double(total) * 100 }
    var remaining: Int { max(0, total - elapsed) }
    var nextMidnight: Date { calendar.date(byAdding: .day, value: 1, to: today) ?? today.addingTimeInterval(86400) }
    func fraction(month number: Int) -> Double {
        if number < month { return 1 }
        if number > month { return 0 }
        return Double(monthDay) / Double(monthLength)
    }
    func reading(events: [HelloCalendarEvent], now: Date) -> CalendarYearReading {
        let dots = Set(days.filter { day in
            guard let end = calendar.date(byAdding: .day, value: 1, to: day) else { return false }
            return events.contains { item in
                item.start < end && ((item.end ?? item.start) > day || calendar.isDate(item.start, inSameDayAs: day))
            }
        })
        let eligible = events.filter { $0.start >= now || ($0.end.map { $0 > now } ?? false) }
        let next = eligible.min {
            $0.start == $1.start ? $0.title < $1.title : $0.start < $1.start
        }
        return .init(daysWithEvents: dots, next: next.map { .event($0) } ?? .empty)
    }
    func refresh(now: Date, event: HelloEventReading) -> Date {
        var next = min(nextMidnight, now.addingTimeInterval(900))
        if case .event(let item) = event {
            if item.start > now { next = min(next, item.start) }
            if let end = item.end, end > now { next = min(next, end) }
        }
        return max(now.addingTimeInterval(1), next)
    }
}
