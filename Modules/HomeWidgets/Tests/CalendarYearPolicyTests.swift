import Foundation

@main struct CalendarYearPolicyTests {
    static func main() {
        let zone = TimeZone(identifier: "America/Argentina/Cordoba")!
        var c = Calendar(identifier: .gregorian)
        c.timeZone = zone
        func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date {
            c.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
        }
        let dec = CalendarYearPolicy(at: date(2026, 12, 13), timeZone: zone)
        precondition(dec.days.count == 14 && c.component(.weekday, from: dec.weekStart) == 2)
        precondition(c.component(.day, from: dec.days[0]) == 7 && c.component(.day, from: dec.days[13]) == 20)
        precondition(dec.total == 365 && dec.elapsed == 347 && dec.remaining == 18)
        precondition(abs(dec.fraction(month: 12) - 13.0/31.0) < 0.0001 && dec.fraction(month: 11) == 1)
        let leap = CalendarYearPolicy(at: date(2028, 2, 29), timeZone: zone)
        precondition(leap.total == 366 && leap.elapsed == 60 && leap.monthLength == 29)
        precondition(leap.fraction(month: 2) == 1 && leap.fraction(month: 3) == 0)
        let start = CalendarYearPolicy(at: date(2027, 1, 1), timeZone: zone)
        let end = CalendarYearPolicy(at: date(2026, 12, 31), timeZone: zone)
        precondition(start.elapsed == 1 && start.remaining == 364 && end.remaining == 0 && end.percent == 100)
        let event = HelloCalendarEvent(title: "Cena", start: date(2026, 12, 17, 20), allDay: false, end: date(2026, 12, 17, 22))
        let value = dec.reading(events: [event], now: date(2026, 12, 13))
        precondition(value.daysWithEvents == [c.startOfDay(for: event.start)] && value.next == .event(event))
        let midnight = HelloCalendarEvent(title: "Evento", start: date(2026, 12, 14), allDay: false, end: date(2026, 12, 15, 0))
        precondition(!dec.reading(events: [midnight], now: date(2026, 12, 13)).daysWithEvents.contains(c.startOfDay(for: midnight.end!)))
        print("CalendarYearPolicy: Monday alignment, calendar days, leap years, month fill and events passed.")
    }
}
