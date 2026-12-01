import Foundation

enum AirportCatalog {
  private(set) static var airports: [Airport] = []

  static func loadIfNeeded() {
    guard airports.isEmpty else { return }
    guard let url = Bundle.main.url(forResource: "airports", withExtension: "json"),
          let data = try? Data(contentsOf: url),
          let decoded = try? JSONDecoder().decode([Airport].self, from: data) else {
      airports = [Airport(iata: "ESB", icao: "LTAC", name: "Esenboğa", city: "Ankara", country: "TR", tz: "Europe/Istanbul"),
                  Airport(iata: "STR", icao: "EDDS", name: "Stuttgart", city: "Stuttgart", country: "DE", tz: "Europe/Berlin")]
      return
    }
    airports = decoded.sorted { $0.city.localizedCompare($1.city) == .orderedAscending }
  }

  static func airport(for iata: String) -> Airport? {
    loadIfNeeded()
    return airports.first { $0.iata.uppercased() == iata.uppercased() }
  }

  static func search(_ query: String) -> [Airport] {
    loadIfNeeded()
    let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
    if q.isEmpty { return airports }
    let lower = q.lowercased()
    return airports.filter {
      $0.iata.lowercased().contains(lower)
        || $0.city.lowercased().contains(lower)
        || $0.name.lowercased().contains(lower)
        || ($0.icao?.lowercased().contains(lower) ?? false)
    }
  }
}