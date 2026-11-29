import Foundation

/// Gelecek tarihli tarife için AeroDataBox (RapidAPI). Ücretsiz Basic plan: https://rapidapi.com/aedbx-aedbx/api/aerodatabox
struct AeroDataBoxClient {
    private let apiKey: String
    private let session: URLSession

    init(apiKey: String, session: URLSession = .shared) {
        self.apiKey = apiKey
        self.session = session
    }

    func fetchBetweenESBAndSTR(on date: String) async throws -> [Flight] {
        let windows = [
            ("00:00", "11:59"),
            ("12:00", "23:59"),
        ]
        var esbOut: [AeroFlightRow] = []
        var strOut: [AeroFlightRow] = []
        for (from, to) in windows {
            esbOut.append(contentsOf: try await fetchDepartures(code: RouteConfig.originIATA, date: date, from: from, to: to))
            strOut.append(contentsOf: try await fetchDepartures(code: RouteConfig.destinationIATA, date: date, from: from, to: to))
        }
        let toSTR = esbOut
            .filter { $0.destinationIATA?.uppercased() == RouteConfig.destinationIATA }
            .map { $0.asFlight(direction: .esbToStr) }
        let toESB = strOut
            .filter { $0.destinationIATA?.uppercased() == RouteConfig.originIATA }
            .map { $0.asFlight(direction: .strToEsb) }
        return (toSTR + toESB).sorted { lhs, rhs in
            if lhs.direction != rhs.direction { return lhs.direction == .esbToStr }
            return lhs.departureLocal < rhs.departureLocal
        }
    }

    private func fetchDepartures(code: String, date: String, from: String, to: String) async throws -> [AeroFlightRow] {
        let fromLocal = "\(date)T\(from)"
        let toLocal = "\(date)T\(to)"
        var components = URLComponents()
        components.scheme = "https"
        components.host = "aerodatabox.p.rapidapi.com"
        components.path = "/flights/airports/iata/\(code)/\(fromLocal)/\(toLocal)"
        components.queryItems = [
            URLQueryItem(name: "direction", value: "Departure"),
            URLQueryItem(name: "withCancelled", value: "true"),
            URLQueryItem(name: "withCodeshared", value: "true"),
            URLQueryItem(name: "withCargo", value: "false"),
        ]
        guard let url = components.url else { throw URLError(.badURL) }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(apiKey, forHTTPHeaderField: "X-RapidAPI-Key")
        request.setValue("aerodatabox.p.rapidapi.com", forHTTPHeaderField: "X-RapidAPI-Host")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }

        if http.statusCode == 401 || http.statusCode == 403 {
            throw AeroDataBoxError.invalidKey
        }
        if http.statusCode == 429 {
            throw AeroDataBoxError.quotaExceeded
        }
        guard (200 ..< 300).contains(http.statusCode) else {
            throw AeroDataBoxError.httpStatus(http.statusCode)
        }

        let decoded = try JSONDecoder().decode(AeroFIDSResponse.self, from: data)
        return decoded.departures
    }
}

enum AeroDataBoxError: LocalizedError {
    case invalidKey
    case quotaExceeded
    case httpStatus(Int)

    var errorDescription: String? {
        switch self {
        case .invalidKey:
            return "RapidAPI anahtarı geçersiz veya yetkisiz."
        case .quotaExceeded:
            return "AeroDataBox aylık kotası doldu."
        case let .httpStatus(code):
            return "AeroDataBox hatası (HTTP \(code))."
        }
    }
}

private struct AeroFIDSResponse: Decodable {
    let departures: [AeroFlightRow]
}

private struct AeroFlightRow: Decodable {
    let number: String?
    let airline: AeroAirline?
    let departure: AeroMovement?
    let arrival: AeroMovement?
    let status: String?

    var destinationIATA: String? {
        arrival?.airport?.iata ?? arrival?.airport?.displayCode
    }

    func asFlight(direction: RouteDirection) -> Flight {
        let fn = number ?? "—"
        let airline = airline?.name ?? airline?.iata ?? "—"
        let dep = departure?.scheduledTime?.local?.hm() ?? "—"
        let arr = arrival?.scheduledTime?.local?.hm() ?? "—"
        let st = status?.nilIfEmpty
        return Flight(
            id: "\(fn)-\(direction.rawValue)-\(dep)-\(arr)",
            flightNumber: fn,
            airlineName: airline,
            departureLocal: dep,
            arrivalLocal: arr,
            status: st,
            direction: direction
        )
    }
}

private struct AeroAirline: Decodable {
    let name: String?
    let iata: String?
}

private struct AeroMovement: Decodable {
    let scheduledTime: AeroScheduledTime?
    let airport: AeroAirport?
}

private struct AeroScheduledTime: Decodable {
    let local: String?
    let utc: String?
}

private struct AeroAirport: Decodable {
    let iata: String?
    let icao: String?
    let displayCode: String?

    enum CodingKeys: String, CodingKey {
        case iata
        case icao
        case displayCode = "displayCode"
    }
}

private extension String {
    func hm() -> String {
        if count >= 16 {
            let parts = split(separator: "T")
            if parts.count == 2 {
                let time = parts[1].prefix(5)
                return String(time)
            }
        }
        if count >= 5, contains(":") {
            return String(prefix(5))
        }
        return self
    }

    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}