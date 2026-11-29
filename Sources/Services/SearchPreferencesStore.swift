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
        return c
    }

    static func save(_ criteria: FlightSearchCriteria) {
        defaults.set(criteria.originIATA, forKey: Key.origin)
        defaults.set(criteria.destinationIATA, forKey: Key.destination)
        defaults.set(criteria.tripMode.rawValue, forKey: Key.tripMode)
        defaults.set(criteria.outboundDate.timeIntervalSince1970, forKey: Key.outbound)
        defaults.set(criteria.returnDate.timeIntervalSince1970, forKey: Key.returnDate)
    }
}