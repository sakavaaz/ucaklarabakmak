import Foundation

struct TrackedFlight: Codable, Equatable, Identifiable, Hashable {
    var originIATA: String
    var destinationIATA: String
    var flightNumber: String
    var outboundDate: Date
    var pinnedAt: Date
    /// For auto-prune ~1 gün after arrival.
    var scheduledArrivalISO: String?

    var id: String {
        let day = TrackedFlightStore.dayKey(outboundDate)
        return "\(flightNumber.uppercased())-\(originIATA.uppercased())-\(destinationIATA.uppercased())-\(day)"
    }

    func matches(_ flight: Flight, travelDate: Date) -> Bool {
        flightNumber.uppercased() == flight.flightNumber.uppercased()
            && originIATA.uppercased() == flight.originIATA.uppercased()
            && destinationIATA.uppercased() == flight.destinationIATA.uppercased()
            && TrackedFlightStore.dayKey(outboundDate) == TrackedFlightStore.dayKey(travelDate)
    }
}

enum TrackedFlightStore {
    static let appGroupSuite = "group.com.sakavaaz.ucaklarabakmak"
    private static let defaultsKey = "tracked.flights.v2"
    private static let mirrorFileName = "tracked_flights.json"

    static func loadAll() -> [TrackedFlight] {
        let list: [TrackedFlight]
        if let data = UserDefaults.standard.data(forKey: defaultsKey),
           let decoded = try? JSONDecoder().decode([TrackedFlight].self, from: data) {
            list = pruneExpired(decoded)
        } else {
            list = migrateLegacySingle()
        }
        mirrorToAppGroup(list)
        return list
    }

    static func isTracked(_ flight: Flight, travelDate: Date) -> Bool {
        loadAll().contains { $0.matches(flight, travelDate: travelDate) }
    }

    @discardableResult
    static func toggle(_ flight: Flight, travelDate: Date) -> Bool {
        var list = loadAll()
        if let idx = list.firstIndex(where: { $0.matches(flight, travelDate: travelDate) }) {
            list.remove(at: idx)
            saveAll(list)
            return false
        }
        let entry = TrackedFlight(
            originIATA: flight.originIATA,
            destinationIATA: flight.destinationIATA,
            flightNumber: flight.flightNumber,
            outboundDate: Calendar.current.startOfDay(for: travelDate),
            pinnedAt: Date(),
            scheduledArrivalISO: flight.scheduledArrivalISO
        )
        list.append(entry)
        saveAll(list)
        return true
    }

    static func remove(id: String) {
        var list = loadAll()
        list.removeAll { $0.id == id }
        saveAll(list)
    }

    static func saveAll(_ flights: [TrackedFlight]) {
        let pruned = pruneExpired(flights)
        if let data = try? JSONEncoder().encode(pruned) {
            UserDefaults.standard.set(data, forKey: defaultsKey)
        }
        mirrorToAppGroup(pruned)
    }

    /// Widget okur; App Group yoksa nil (widget AppIntent’e düşer).
    static func readMirroredForWidget() -> [TrackedFlight] {
        guard let url = appGroupFileURL(), let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([TrackedFlight].self, from: data) else {
            return []
        }
        return pruneExpired(decoded)
    }

    static func appGroupFileURL() -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupSuite)?
            .appendingPathComponent(mirrorFileName)
    }

    static func dayKey(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar.current
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    private static func migrateLegacySingle() -> [TrackedFlight] {
        guard let legacy = UserDefaults.standard.data(forKey: "tracked.flight"),
              let one = try? JSONDecoder().decode(TrackedFlightLegacy.self, from: legacy) else {
            return []
        }
        let migrated = TrackedFlight(
            originIATA: one.originIATA,
            destinationIATA: one.destinationIATA,
            flightNumber: one.flightNumber,
            outboundDate: one.outboundDate,
            pinnedAt: Date(),
            scheduledArrivalISO: nil
        )
        UserDefaults.standard.removeObject(forKey: "tracked.flight")
        saveAll([migrated])
        return [migrated]
    }

    private struct TrackedFlightLegacy: Codable {
        var originIATA: String
        var destinationIATA: String
        var flightNumber: String
        var outboundDate: Date
    }

    private static func pruneExpired(_ list: [TrackedFlight]) -> [TrackedFlight] {
        let cutoff = Date().addingTimeInterval(-86_400)
        return list.filter { track in
            guard let iso = track.scheduledArrivalISO,
                  let arrival = FlightPresentation.parseISO(iso) else {
                return true
            }
            return arrival.addingTimeInterval(86_400) > cutoff
        }
    }

    private static func mirrorToAppGroup(_ flights: [TrackedFlight]) {
        guard let url = appGroupFileURL(),
              let data = try? JSONEncoder().encode(flights) else { return }
        try? data.write(to: url, options: .atomic)
    }
}