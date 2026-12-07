import Foundation

/// Ücretsiz uçuş programı / FIDS — https://asemanjoo.ir/en/data/api
struct AsemanjooClient {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetch(origin: String, destination: String, on calendarDay: Date) async throws -> [Flight] {
        guard let originAP = AirportCatalog.airport(for: origin),
              let destAP = AirportCatalog.airport(for: destination) else {
            return []
        }

        let afterHours = Self.hoursAfter(for: calendarDay)
        let dayKey = Self.localDayKey(calendarDay, timeZone: originAP.timeZone)

        async let originDep = fetchBoard(iata: origin, kind: "dep", afterHours: afterHours)
        async let originArr = fetchBoard(iata: origin, kind: "arr", afterHours: afterHours)
        async let destDep = fetchBoard(iata: destination, kind: "dep", afterHours: afterHours)
        async let destArr = fetchBoard(iata: destination, kind: "arr", afterHours: afterHours)

        let rows = try await originDep + originArr + destDep + destArr
        return Self.mergeFlights(
            rows: rows,
            origin: origin.uppercased(),
            destination: destination.uppercased(),
            selectedDay: dayKey,
            originAP: originAP,
            destAP: destAP
        )
    }

    private func fetchBoard(iata: String, kind: String, afterHours: Int) async throws -> [BoardRow] {
        var components = URLComponents(string: "https://asemanjoo.ir/api/airport/\(iata)/board")!
        components.queryItems = [
            URLQueryItem(name: "kind", value: kind),
            URLQueryItem(name: "after", value: String(afterHours)),
        ]
        guard let url = components.url else { throw URLError(.badURL) }

        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        if http.statusCode == 429 { throw AsemanjooError.rateLimited }
        guard (200 ..< 300).contains(http.statusCode) else {
            throw AsemanjooError.httpStatus(http.statusCode)
        }

        let decoded = try JSONDecoder().decode(BoardResponse.self, from: data)
        return decoded.rows
    }

    private struct LegAccumulator {
        var originDep: BoardRow?
        var destArr: BoardRow?
        var fallback: BoardRow?
    }

    private static func mergeFlights(
        rows: [BoardRow],
        origin: String,
        destination: String,
        selectedDay: String,
        originAP: Airport,
        destAP: Airport
    ) -> [Flight] {
        let originTZ = originAP.timeZone
        let destTZ = destAP.timeZone
        var byKey: [String: LegAccumulator] = [:]

        for row in rows {
            let pair = (row.orig?.uppercased(), row.dest?.uppercased())
            guard pair == (origin, destination), let sched = row.schedTs else { continue }

            let dayOK = localDayKeyFromISO(sched, timeZone: originTZ) == selectedDay
                || localDayKeyFromISO(sched, timeZone: destTZ) == selectedDay
            guard dayOK else { continue }

            let fn = row.flightNumber ?? "?"
            var acc = byKey[fn] ?? LegAccumulator()
            acc.fallback = acc.fallback ?? row
            if row.orig?.uppercased() == origin {
                acc.originDep = preferDeparture(existing: acc.originDep, candidate: row)
            }
            if row.dest?.uppercased() == destination {
                acc.destArr = preferArrival(existing: acc.destArr, candidate: row)
            }
            byKey[fn] = acc
        }

        return byKey.compactMap { fn, acc in
            guard let depRow = acc.originDep, let depISO = depRow.schedTs else { return nil }
            let arrRow = acc.destArr
            let statusRow = depRow

            var arrISO = arrRow?.schedTs
            var arrivalIsEstimate = false
            if arrISO == nil, let depDate = parseISO(depISO) {
                let est = FlightScheduleLogic.estimateArrivalDate(
                    departure: depDate,
                    from: originAP,
                    to: destAP
                )
                arrISO = FlightScheduleLogic.formatISO(est)
                arrivalIsEstimate = true
            }

            let dep = hm(depISO, tz: originTZ)
            let arr = hm(arrISO, tz: destTZ)
            let duration = durationMinutes(depISO: depISO, arrISO: arrISO)
            let opsRow = depRow

            return Flight(
                id: "\(fn)-\(origin)-\(destination)-\(depISO)",
                flightNumber: statusRow.flightNumber ?? fn,
                airlineName: statusRow.airlineEn ?? statusRow.airlineFa ?? "—",
                airlineIATA: airlineCode(from: statusRow.flightNumber),
                originIATA: origin,
                destinationIATA: destination,
                departureLocal: dep,
                arrivalLocal: arr,
                durationMinutes: duration,
                departureTerminal: depRow.depTerminal,
                arrivalTerminal: arrRow?.arrTerminal,
                gate: depRow.gate,
                status: statusText(row: statusRow),
                dataSource: "Asemanjoo",
                scheduledDepartureISO: depISO,
                scheduledArrivalISO: arrISO,
                estimatedDepartureISO: estimateISO(scheduled: depRow.schedTs, operational: depRow.ts),
                estimatedArrivalISO: arrivalIsEstimate
                    ? nil
                    : estimateISO(scheduled: arrRow?.schedTs, operational: arrRow?.ts),
                departureDelayMinutes: delayMinutes(delaySeconds: depRow.delayS),
                arrivalDelayMinutes: arrivalIsEstimate ? nil : delayMinutes(delaySeconds: arrRow?.delayS),
                arrivalGate: arrRow?.gate,
                baggageBelt: arrRow?.baggageBelt,
                aircraftType: opsRow.aircraftType,
                aircraftRegistration: opsRow.reg,
                callsign: opsRow.callsign,
                statusDetail: statusRow.statusTextEn?.nilIfBlank ?? statusRow.statusText?.nilIfBlank,
                flightStage: statusRow.flightStage,
                delayStatus: statusRow.delayStatus,
                codeshareNumbers: nil,
                arrivalIsEstimate: arrivalIsEstimate
            )
        }
        .sorted { $0.departureLocal < $1.departureLocal }
    }

    private static func estimateISO(scheduled: String?, operational: String?) -> String? {
        guard let operational else { return nil }
        guard let scheduled else { return operational }
        return operational == scheduled ? nil : operational
    }

    private static func delayMinutes(delaySeconds: Int?) -> Int? {
        guard let delaySeconds, delaySeconds != 0 else { return nil }
        return delaySeconds / 60
    }

    private static func preferDeparture(existing: BoardRow?, candidate: BoardRow) -> BoardRow {
        guard let existing else { return candidate }
        if candidate.depTerminal != nil, existing.depTerminal == nil { return candidate }
        if candidate.gate != nil, existing.gate == nil { return candidate }
        if candidate.ts != nil, existing.ts == nil { return candidate }
        return existing
    }

    private static func preferArrival(existing: BoardRow?, candidate: BoardRow) -> BoardRow {
        guard let existing else { return candidate }
        if candidate.arrTerminal != nil, existing.arrTerminal == nil { return candidate }
        if candidate.baggageBelt != nil, existing.baggageBelt == nil { return candidate }
        if candidate.flightStage != nil, existing.flightStage == nil { return candidate }
        if candidate.ts != nil, existing.ts == nil { return candidate }
        return existing
    }

    private static func airlineCode(from flightNumber: String?) -> String? {
        guard let flightNumber else { return nil }
        let letters = flightNumber.prefix { $0.isLetter }
        let code = String(letters).uppercased()
        return code.isEmpty ? nil : String(code.prefix(3))
    }

    private static func durationMinutes(depISO: String?, arrISO: String?) -> Int? {
        guard let depISO, let arrISO, let dep = parseISO(depISO), let arr = parseISO(arrISO) else { return nil }
        let mins = Int(arr.timeIntervalSince(dep) / 60)
        return mins > 0 ? mins : nil
    }

    private static func hm(_ iso: String?, tz: TimeZone) -> String {
        guard let iso, let date = parseISO(iso) else { return "—" }
        return formatHM(date, timeZone: tz)
    }

    private static func statusText(row: BoardRow) -> String? {
        if let en = row.statusTextEn?.nilIfBlank { return en }
        if let stage = row.flightStage, !stage.isEmpty, stage != "SCHEDULED" {
            if let mapped = turkishStatus(stage: stage) { return mapped }
        }
        if let delay = row.delayStatus, !delay.isEmpty {
            switch delay.uppercased() {
            case "GREEN": return "Zamanında"
            case "YELLOW": return "Hafif gecikme"
            case "RED": return "Gecikme"
            default: break
            }
        }
        if row.source == "schedule" { return "Planlanan" }
        return row.flightStage == "SCHEDULED" ? "Planlanan" : nil
    }

    private static func turkishStatus(stage: String) -> String? {
        switch stage.uppercased() {
        case "ON_GROUND", "TAXIING": return "Yer operasyonu"
        case "DEPARTED", "EN_ROUTE", "AIRBORNE": return "Havada"
        case "LANDED": return "İndi"
        case "CANCELLED": return "İptal"
        default: return nil
        }
    }

    static func hoursAfter(for selectedDate: Date) -> Int {
        let cal = Calendar.current
        let start = cal.startOfDay(for: selectedDate)
        guard let endOfDay = cal.date(byAdding: .day, value: 1, to: start)?.addingTimeInterval(-1) else {
            return 36
        }
        let hours = Int(ceil(endOfDay.timeIntervalSince(Date()) / 3600))
        return min(48, max(12, hours))
    }

    static func localDayKey(_ date: Date, timeZone: TimeZone) -> String {
        var cal = Calendar.current
        cal.timeZone = timeZone
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    private static func localDayKeyFromISO(_ iso: String, timeZone: TimeZone) -> String {
        guard let date = parseISO(iso) else { return "" }
        return localDayKey(date, timeZone: timeZone)
    }

    private static func parseISO(_ iso: String) -> Date? {
        FlightPresentation.parseISO(iso)
    }

    private static func formatHM(_ date: Date, timeZone: TimeZone) -> String {
        let f = DateFormatter()
        f.timeZone = timeZone
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }
}

enum AsemanjooError: LocalizedError {
    case rateLimited
    case httpStatus(Int)

    var errorDescription: String? {
        switch self {
        case .rateLimited:
            return "Asemanjoo istek sınırına ulaşıldı; bir dakika sonra yenileyin."
        case let .httpStatus(code):
            return "Asemanjoo hatası (HTTP \(code))."
        }
    }
}

private struct BoardResponse: Decodable {
    let rows: [BoardRow]
}

private struct BoardRow: Decodable {
    let flightNumber: String?
    let airlineEn: String?
    let airlineFa: String?
    let schedTs: String?
    let ts: String?
    let delayS: Int?
    let callsign: String?
    let reg: String?
    let aircraftType: String?
    let orig: String?
    let dest: String?
    let flightStage: String?
    let delayStatus: String?
    let source: String?
    let depTerminal: String?
    let arrTerminal: String?
    let gate: String?
    let baggageBelt: String?
    let statusText: String?
    let statusTextEn: String?

    enum CodingKeys: String, CodingKey {
        case flightNumber = "flight_number"
        case airlineEn = "airline_en"
        case airlineFa = "airline_fa"
        case schedTs = "sched_ts"
        case ts
        case delayS = "delay_s"
        case callsign
        case reg
        case aircraftType = "aircraft_type"
        case orig, dest
        case flightStage = "flight_stage"
        case delayStatus = "delay_status"
        case source
        case depTerminal = "dep_terminal"
        case arrTerminal = "arr_terminal"
        case gate
        case baggageBelt = "baggage_belt"
        case statusText = "status_text"
        case statusTextEn = "status_text_en"
    }
}

private extension String {
    var nilIfBlank: String? {
        let t = trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }
}