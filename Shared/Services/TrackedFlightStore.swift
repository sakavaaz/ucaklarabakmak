import Foundation

/// Uygulama içi izlenen uçuş (App Group yok; widget kendi AppIntent yapılandırmasını kullanır).
struct TrackedFlight: Codable, Equatable {
    var originIATA: String
    var destinationIATA: String
    var flightNumber: String
    var outboundDate: Date
}

enum TrackedFlightStore {
    private static let key = "tracked.flight"

    static func load() -> TrackedFlight? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(TrackedFlight.self, from: data)
    }

    static func save(_ flight: TrackedFlight) {
        if let data = try? JSONEncoder().encode(flight) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}