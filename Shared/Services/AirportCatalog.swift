import Foundation

enum AirportCatalog {
    private(set) static var airports: [Airport] = []

    static func loadIfNeeded() {
        guard airports.isEmpty else { return }
        guard let url = Bundle.main.url(forResource: "airports", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([Airport].self, from: data) else {
            airports = [
                Airport(iata: "ESB", icao: "LTAC", name: "Esenboğa", city: "Ankara", country: "TR", tz: "Europe/Istanbul", lat: 40.1281, lon: 32.9951),
                Airport(iata: "STR", icao: "EDDS", name: "Stuttgart", city: "Stuttgart", country: "DE", tz: "Europe/Berlin", lat: 48.6899, lon: 9.2219),
            ]
            return
        }
        airports = decoded.sorted { $0.city.localizedCompare($1.city) == .orderedAscending }
    }

    static var airportCount: Int {
        loadIfNeeded()
        return airports.count
    }

    static func airport(for iata: String) -> Airport? {
        loadIfNeeded()
        return airports.first { $0.iata.uppercased() == iata.uppercased() }
    }

    static func search(_ query: String) -> [Airport] {
        loadIfNeeded()
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return airports }
        let needle = normalizeForSearch(q)
        return airports.filter {
            normalizeForSearch($0.iata).contains(needle)
                || normalizeForSearch($0.city).contains(needle)
                || normalizeForSearch($0.name).contains(needle)
                || normalizeForSearch($0.country).contains(needle)
                || ($0.icao.map { normalizeForSearch($0).contains(needle) } ?? false)
        }
    }

  /// Turkish-friendly diacritic- and case-insensitive substring match.
    private static func normalizeForSearch(_ value: String) -> String {
        value.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "tr_TR"))
    }
}