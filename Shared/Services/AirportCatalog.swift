import Foundation

enum AirportCatalog {
    private(set) static var airports: [Airport] = []
    private(set) static var loadIssue: String?

    private static let popularIATA = [
        "IST", "SAW", "ESB", "ADB", "AYT", "DLM", "BJV", "GZT", "TZX",
        "FRA", "MUC", "STR", "BER", "DUS", "HAM", "CGN",
    ]

    static func loadIfNeeded() {
        guard airports.isEmpty else { return }
        guard let url = Bundle.main.url(forResource: "airports", withExtension: "json") else {
            loadIssue = "airports.json bundle’da yok"
            airports = Self.fallbackPair
            return
        }
        do {
            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder().decode([Airport].self, from: data)
            guard decoded.count > 100 else {
                loadIssue = "airports.json çok az kayıt içeriyor (\(decoded.count))"
                airports = Self.fallbackPair
                return
            }
            airports = decoded.sorted { $0.city.localizedCompare($1.city) == .orderedAscending }
            loadIssue = nil
        } catch {
            loadIssue = "airports.json okunamadı: \(error.localizedDescription)"
            airports = Self.fallbackPair
        }
    }

    private static let fallbackPair: [Airport] = [
        Airport(iata: "ESB", icao: "LTAC", name: "Esenboğa", city: "Ankara", country: "TR", tz: "Europe/Istanbul", lat: 40.1281, lon: 32.9951),
        Airport(iata: "STR", icao: "EDDS", name: "Stuttgart", city: "Stuttgart", country: "DE", tz: "Europe/Berlin", lat: 48.6899, lon: 9.2219),
    ]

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
        if q.isEmpty { return emptyBrowseList() }
        let needle = normalizeForSearch(q)
        return airports.filter {
            normalizeForSearch($0.iata).contains(needle)
                || normalizeForSearch($0.city).contains(needle)
                || normalizeForSearch($0.name).contains(needle)
                || normalizeForSearch($0.country).contains(needle)
                || ($0.icao.map { normalizeForSearch($0).contains(needle) } ?? false)
        }
    }

    /// TR/DE and popular hubs first; full catalog still available via search.
    private static func emptyBrowseList() -> [Airport] {
        var seen = Set<String>()
        var list: [Airport] = []
        for code in popularIATA {
            if let ap = airport(for: code), seen.insert(ap.iata).inserted {
                list.append(ap)
            }
        }
        for ap in airports where (ap.country == "TR" || ap.country == "DE") && seen.insert(ap.iata).inserted {
            list.append(ap)
        }
        return list
    }

    private static func normalizeForSearch(_ value: String) -> String {
        value.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "tr_TR"))
    }
}