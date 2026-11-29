import Foundation

/// Ücretsiz, anahtarsız deneme (günde 1 arama). ESB için kapsam sınırlı; gelecek tarihlerde çoğu zaman boş döner.
struct Navo24Client {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchESBtoSTR(on date: String) async throws -> [Flight] {
        var components = URLComponents(string: "https://flight.navo24.com/api/v1/flights")!
        components.queryItems = [
            URLQueryItem(name: "from", value: FlightQuery.originIATA),
            URLQueryItem(name: "to", value: FlightQuery.destinationIATA),
            URLQueryItem(name: "date", value: date),
            URLQueryItem(name: "days", value: "1"),
        ]
        guard let url = components.url else { throw URLError(.badURL) }

        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }

        if http.statusCode == 429 {
            throw Navo24Error.rateLimited
        }
        guard (200 ..< 300).contains(http.statusCode) else {
            throw Navo24Error.httpStatus(http.statusCode)
        }

        let decoded = try JSONDecoder().decode(NavoFlightsResponse.self, from: data)
        return decoded.data.compactMap { leg -> Flight? in
            let dep = leg.timeLocal
            let arr = leg.arrivalLocalTime ?? "—"
            return Flight(
                id: "\(leg.flightNo)-\(leg.date)-\(dep)",
                flightNumber: leg.flightNo,
                airlineName: leg.airline.name,
                departureLocal: dep,
                arrivalLocal: arr,
                status: leg.status.nilIfEmpty
            )
        }
    }
}

enum Navo24Error: LocalizedError {
    case rateLimited
    case httpStatus(Int)

    var errorDescription: String? {
        switch self {
        case .rateLimited:
            return "Navo24 ücretsiz arama limiti doldu."
        case let .httpStatus(code):
            return "Navo24 hatası (HTTP \(code))."
        }
    }
}

private struct NavoFlightsResponse: Decodable {
    let data: [NavoLeg]
}

private struct NavoLeg: Decodable {
    let flightNo: String
    let airline: NavoAirline
    let date: String
    let timeLocal: String
    let departureUtc: String?
    let arrivalUtc: String?
    let status: String

    enum CodingKeys: String, CodingKey {
        case flightNo = "flight_no"
        case airline
        case date
        case timeLocal = "time_local"
        case departureUtc = "departure_utc"
        case arrivalUtc = "arrival_utc"
        case status
    }

    var arrivalLocalTime: String? {
        guard let arrivalUtc else { return nil }
        return NavoLeg.formatUtcToLocalHm(arrivalUtc, timeZoneId: "Europe/Berlin")
    }

    private static func formatUtcToLocalHm(_ iso: String, timeZoneId: String) -> String? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        guard let date = formatter.date(from: iso) else { return nil }
        let out = DateFormatter()
        out.timeZone = TimeZone(identifier: timeZoneId)
        out.dateFormat = "HH:mm"
        return out.string(from: date)
    }
}

private struct NavoAirline: Decodable {
    let name: String
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}