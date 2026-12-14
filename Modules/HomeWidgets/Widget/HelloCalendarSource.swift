import Foundation
import EventKit

actor HelloCalendarSource {
    static let shared = HelloCalendarSource()
    private let store = EKEventStore()
    private var yearCache: (windowStart: Date, fetched: Date, value: CalendarYearReading)?
    // Reuse the existing EventKit store without changing Hello's query.
    func readCalendarYear(at now: Date, useCached: Bool) -> CalendarYearReading {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else {
            yearCache = nil
            return .init(daysWithEvents: [], next: .permission)
        }
        let window = CalendarYearPolicy(at: now)
        if useCached, let cached = yearCache, cached.windowStart == window.weekStart,
           (0...900).contains(now.timeIntervalSince(cached.fetched)) {
            return cached.value
        }
        store.reset()
        let calendars = store.calendars(for: .event)
        guard !calendars.isEmpty else { return .empty }
        guard let end = window.calendar.date(byAdding: .day, value: 60, to: window.today) else {
            return .init(daysWithEvents: [], next: .unavailable)
        }
        let predicate = store.predicateForEvents(withStart: window.weekStart, end: end, calendars: calendars)
        let events = store.events(matching: predicate).compactMap { item -> HelloCalendarEvent? in
            guard item.status != .canceled, let start = item.startDate, let end = item.endDate else { return nil }
            let name = (item.title ?? "").split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
            return .init(title: name.isEmpty ? "Evento" : name, start: start, allDay: item.isAllDay, end: end)
        }
        let result = window.reading(events: events, now: now)
        yearCache = (window.weekStart, now, result)
        return result
    }

    func read(at now: Date) -> HelloEventReading {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else { return .permission }
        store.reset()
        // Include every available calendar (subscribed holidays, birthdays,
        // work, personal, etc.). Do not filter by source or calendar type.
        let calendars = store.calendars(for: .event)
        guard !calendars.isEmpty else { return .empty }
        let calendar = Calendar.autoupdatingCurrent
        guard let limit = calendar.date(byAdding: .day, value: 2, to: calendar.startOfDay(for: now)) else { return .unavailable }
        let predicate = store.predicateForEvents(withStart: calendar.startOfDay(for: now), end: limit, calendars: calendars)
        let items = store.events(matching: predicate).compactMap { event -> HelloCalendarEvent? in
            guard event.status != .canceled, let start = event.startDate, let end = event.endDate,
                  start < limit, end > now else { return nil }
            let clean = (event.title ?? "").split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
            return HelloCalendarEvent(title: clean.isEmpty ? "Evento" : clean, start: start, allDay: event.isAllDay, end: end)
        }
        return HelloEventPolicy.next(items, at: now, calendar: calendar)
    }
}
