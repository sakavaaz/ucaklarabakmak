import Foundation

/// Gelecek tarihli tarife için AeroDataBox (RapidAPI). Ücretsiz Basic plan: https://rapidapi.com/aedbx-aedbx/api/aerodatabox
struct AeroDataBoxClient {
    private let apiKey: String
    private let session: URLSession

    init(apiKey: String, session: URLSession = .shared) {
        self.apiKey = apiKey
        self.session = session
    }

    func fetch(origin: String, destination: String, on date: String) async throws -> [Flight] {
        let originUP = origin.uppercased()
        let destUP = destination.uppercased()
        let windows = [("00:00", "11:59"), ("12:00", "23:59")]
        var departures: [AeroFlightRow] = []
        for (from, to) in windows {
            departures.append(contentsOf: try await fetchDepartures(code: originUP, date: date, from: from, to: to))
        }
        return departures
            .filter { $0.destinationIATA?.uppercased() == destUP }
            .map { $0.asFlight(origin: originUP, destination: destUP) }
            .sorted { $0.departureLocal < $1.departureLocal }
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
    let aircraft: AeroAircraft?
    let codeshared: [AeroCodeshareRef]?

    var destinationIATA: String? {
        arrival?.airport?.iata ?? arrival?.airport?.displayCode
    }

    func asFlight(origin: String, destination: String) -> Flight {
        let fn = number ?? "—"
        let airlineName = airline?.name ?? airline?.iata ?? "—"
        let schedDep = departure?.scheduledTime?.local
        let schedArr = arrival?.scheduledTime?.local
        let dep = schedDep?.hm() ?? "—"
        let arr = schedArr?.hm() ?? "—"
        let st = status?.nilIfEmpty
        let dur = AeroFlightRow.durationMinutes(dep: schedDep, arr: schedArr)

        let estDep = departure?.revisedTime?.local?.nilIfEmpty
        let estArr = arrival?.revisedTime?.local?.nilIfEmpty
        let depDelay = Self.delayMinutes(scheduled: schedDep, revised: estDep)
        let arrDelay = Self.delayMinutes(scheduled: schedArr, revised: estArr)

        let shares = codeshared?.compactMap { $0.number?.nilIfEmpty }.filter { !$0.isEmpty }

        return Flight(
            id: "\(fn)-\(origin)-\(destination)-\(dep)-\(arr)",
            flightNumber: fn,
            airlineName: airlineName,
            airlineIATA: airline?.iata,
            originIATA: origin,
            destinationIATA: destination,
            departureLocal: dep,
            arrivalLocal: arr,
            durationMinutes: dur,
            departureTerminal: departure?.terminal?.nilIfEmpty,
            arrivalTerminal: arrival?.terminal?.nilIfEmpty,
            gate: departure?.gate?.nilIfEmpty,
            status: st,
            dataSource: "AeroDataBox",
            scheduledDepartureISO: schedDep,
            scheduledArrivalISO: schedArr,
            estimatedDepartureISO: estDep == schedDep ? nil : estDep,
            estimatedArrivalISO: estArr == schedArr ? nil : estArr,
            departureDelayMinutes: depDelay,
            arrivalDelayMinutes: arrDelay,
            arrivalGate: arrival?.gate?.nilIfEmpty,
            baggageBelt: arrival?.baggage?.nilIfEmpty,
            aircraftType: aircraft?.model?.nilIfEmpty,
            aircraftRegistration: aircraft?.reg?.nilIfEmpty,
            callsign: nil,
            statusDetail: status?.nilIfEmpty,
            flightStage: nil,
            delayStatus: nil,
            codeshareNumbers: shares?.isEmpty == false ? shares : nil,
            arrivalIsEstimate: false,
            departureIsEstimate: false
        )
    }

    private static func durationMinutes(dep: String?, arr: String?) -> Int? {
        guard let dep, let arr,
              let d = parseLocalISO(dep), let a = parseLocalISO(arr) else { return nil }
        let mins = Int(a.timeIntervalSince(d) / 60)
        return mins > 0 ? mins : nil
    }

    private static func delayMinutes(scheduled: String?, revised: String?) -> Int? {
        guard let scheduled, let revised,
              let s = parseLocalISO(scheduled), let r = parseLocalISO(revised) else { return nil }
        let mins = Int(r.timeIntervalSince(s) / 60)
        return mins != 0 ? mins : nil
    }

    private static func parseLocalISO(_ local: String) -> Date? {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        if let d = f.date(from: local) { return d }
        f.dateFormat = "yyyy-MM-dd'T'HH:mm"
        return f.date(from: local)
    }
}

private struct AeroAirline: Decodable {
    let name: String?
    let iata: String?
}

private struct AeroAircraft: Decodable {
    let reg: String?
    let model: String?
}

private struct AeroCodeshareRef: Decodable {
    let number: String?
}

private struct AeroMovement: Decodable {
    let scheduledTime: AeroScheduledTime?
    let revisedTime: AeroScheduledTime?
    let airport: AeroAirport?
    let terminal: String?
    let gate: String?
    let baggage: String?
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
        case iata, icao
        case displayCode = "displayCode"
    }
}

private extension String {
    func hm() -> String {
        let normalized = replacingOccurrences(of: " ", with: "T")
        if let date = FlightPresentation.parseISO(normalized) ?? FlightPresentation.parseISO(self) {
            let f = DateFormatter()
            f.timeZone = .current
            f.dateFormat = "HH:mm"
            return f.string(from: date)
        }
        if count >= 16 {
            let parts = split(separator: "T")
            if parts.count == 2 { return String(parts[1].prefix(5)) }
            let spaceParts = split(separator: " ")
            if spaceParts.count == 2 { return String(spaceParts[1].prefix(5)) }
        }
        if count >= 5, contains(":") { return String(prefix(5)) }
        return self
    }

    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}