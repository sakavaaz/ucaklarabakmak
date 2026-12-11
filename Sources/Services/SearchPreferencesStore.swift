import Foundation

enum SearchPreferencesStore {
    private static let defaults = UserDefaults.standard
    private enum Key {
        static let origin = "search.origin"
        static let destination = "search.destination"
        static let tripMode = "search.tripMode"
        static let outbound = "search.outbound"
        static let returnDate = "search.return"
    }

    static func load() -> FlightSearchCriteria {
        var c = FlightSearchCriteria()
        if let o = defaults.string(forKey: Key.origin) { c.originIATA = o }
        if let d = defaults.string(forKey: Key.destination) { c.destinationIATA = d }
        if let m = defaults.string(forKey: Key.tripMode), let mode = TripMode(rawValue: m) {
            c.tripMode = mode
        }
        if let t = defaults.object(forKey: Key.outbound) as? TimeInterval {
            c.outboundDate = Date(timeIntervalSince1970: t)
        }
        if let t = defaults.object(forKey: Key.returnDate) as? TimeInterval {
            c.returnDate = Date(timeIntervalSince1970: t)
        }
        clampDates(&c)
        return c
    }

    static func save(_ criteria: FlightSearchCriteria) {
        var c = criteria
        clampDates(&c)
        defaults.set(c.originIATA, forKey: Key.origin)
        defaults.set(c.destinationIATA, forKey: Key.destination)
        defaults.set(c.tripMode.rawValue, forKey: Key.tripMode)
        defaults.set(c.outboundDate.timeIntervalSince1970, forKey: Key.outbound)
        defaults.set(c.returnDate.timeIntervalSince1970, forKey: Key.returnDate)
    }

    static func clampDates(_ criteria: inout FlightSearchCriteria) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let hasKey = !(KeychainHelper.loadRapidAPIKey()?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
        let horizon = hasKey ? 60 : 2
        let end = cal.date(byAdding: .day, value: horizon, to: today) ?? today
        let range = today ... end
        criteria.outboundDate = clamp(criteria.outboundDate, in: range)
        criteria.returnDate = clamp(max(criteria.returnDate, criteria.outboundDate), in: criteria.outboundDate ... end)
    }

    private static func clamp(_ date: Date, in range: ClosedRange<Date>) -> Date {
        min(max(date, range.lowerBound), range.upperBound)
    }
}