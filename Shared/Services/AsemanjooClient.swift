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
        let selectedDayKey = Self.pickerCalendarDayKey(calendarDay)

        async let originDepTask = fetchBoard(iata: origin, kind: "dep", afterHours: afterHours, calendarDay: calendarDay)
        async let destArrTask = fetchBoard(
            iata: destination,
            kind: "arr",
            afterHours: afterHours,
            calendarDay: calendarDay
        )

        let originDep = (try? await originDepTask) ?? []
        let destArr = (try? await destArrTask) ?? []

        let tagged =
            originDep.map { TaggedBoardRow(row: $0, provenance: .originDep) }
            + destArr.map { TaggedBoardRow(row: $0, provenance: .destArr) }

        return Self.mergeFlights(
            rows: tagged,
            origin: origin.uppercased(),
            destination: destination.uppercased(),
            selectedDayKey: selectedDayKey,
            originAP: originAP,
            destAP: destAP
        )
    }

    private func fetchBoard(iata: String, kind: String, afterHours: Int, calendarDay: Date) async throws -> [BoardRow] {
        var components = URLComponents(string: "https://asemanjoo.ir/api/airport/\(iata)/board")!
        var queryItems = [
            URLQueryItem(name: "kind", value: kind),
            URLQueryItem(name: "after", value: String(afterHours)),
            URLQueryItem(name: "before", value: Self.boardBeforeParameter(for: calendarDay)),
        ]
        components.queryItems = queryItems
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

    enum BoardProvenance: String {
        case originDep
        case destArr
    }

    struct TaggedBoardRow {
        let row: BoardRow
        let provenance: BoardProvenance
    }

    private struct LegAccumulator {
        var originDep: BoardRow?
        var destArr: BoardRow?
    }

    // MARK: - Merge (CI fixture tests mirror this logic in Scripts/verify_asemanjoo_merge.py)

    static func mergeFlights(
        rows: [TaggedBoardRow],
        origin: String,
        destination: String,
        selectedDayKey: String,
        originAP: Airport,
        destAP: Airport
    ) -> [Flight] {
        let originTZ = originAP.timeZone
        let destTZ = destAP.timeZone
        var byKey: [String: LegAccumulator] = [:]

        for tagged in rows {
            let row = tagged.row
            let pair = (row.orig?.uppercased(), row.dest?.uppercased())
            guard pair == (origin, destination) else { continue }

            let fn = (row.flightNumber ?? "?").uppercased()

            switch tagged.provenance {
            case .originDep:
                guard let sched = row.schedTs else { continue }
                guard originLocalDayKey(iso: sched, timeZone: originTZ) == selectedDayKey else { continue }
                let key = legKey(flightNumber: fn, departureISO: sched, originTZ: originTZ)
                var acc = byKey[key] ?? LegAccumulator()
                acc.originDep = preferDeparture(existing: acc.originDep, candidate: row)
                byKey[key] = acc
            case .destArr:
                guard let arrSched = row.schedTs, let arrDate = parseISO(arrSched) else { continue }
                var attachedToDep = false
                for key in byKey.keys where key.hasPrefix("\(fn)|") {
                    var acc = byKey[key]!
                    acc.destArr = preferArrival(existing: acc.destArr, candidate: row)
                    byKey[key] = acc
                    attachedToDep = true
                }
                if attachedToDep { continue }

                let estDep = FlightScheduleLogic.estimateDepartureDate(
                    arrival: arrDate,
                    from: originAP,
                    to: destAP
                )
                guard localDayKey(estDep, timeZone: originTZ) == selectedDayKey else { continue }
                let depISO = FlightScheduleLogic.formatISO(estDep)
                let key = legKey(flightNumber: fn, departureISO: depISO, originTZ: originTZ)
                var acc = byKey[key] ?? LegAccumulator()
                acc.destArr = preferArrival(existing: acc.destArr, candidate: row)
                byKey[key] = acc
            }
        }

        return byKey.compactMap { key, acc in
            buildFlight(
                key: key,
                acc: acc,
                origin: origin,
                destination: destination,
                originAP: originAP,
                destAP: destAP,
                originTZ: originTZ,
                destTZ: destTZ
            )
        }
        .sorted { $0.departureLocal < $1.departureLocal }
    }

    private static func buildFlight(
        key: String,
        acc: LegAccumulator,
        origin: String,
        destination: String,
        originAP: Airport,
        destAP: Airport,
        originTZ: TimeZone,
        destTZ: TimeZone
    ) -> Flight? {
        let fn = key.split(separator: "|", maxSplits: 1).first.map(String.init) ?? key
        let depRow = acc.originDep
        let arrRow = acc.destArr
        guard depRow != nil || arrRow != nil else { return nil }

        var depISO = depRow?.schedTs
        var departureIsEstimate = false
        if depISO == nil, let arrISO = arrRow?.schedTs, let arrDate = parseISO(arrISO) {
            depISO = FlightScheduleLogic.formatISO(
                FlightScheduleLogic.estimateDepartureDate(arrival: arrDate, from: originAP, to: destAP)
            )
            departureIsEstimate = true
        }
        guard let depISO else { return nil }

        var arrISO = arrRow?.schedTs
        var arrivalIsEstimate = false
        if arrISO == nil, let depDate = parseISO(depISO) {
            arrISO = FlightScheduleLogic.formatISO(
                FlightScheduleLogic.estimateArrivalDate(departure: depDate, from: originAP, to: destAP)
            )
            arrivalIsEstimate = true
        } else if depISO == arrISO, arrRow == nil {
            if let depDate = parseISO(depISO) {
                arrISO = FlightScheduleLogic.formatISO(
                    FlightScheduleLogic.estimateArrivalDate(departure: depDate, from: originAP, to: destAP)
                )
                arrivalIsEstimate = true
            }
        }
        guard let arrISO else { return nil }

        let dep = hm(depISO, tz: originTZ)
        let arr = hm(arrISO, tz: destTZ)
        if dep == arr, !arrivalIsEstimate, !departureIsEstimate { return nil }

        let statusRow = depRow ?? arrRow!
        let duration = durationMinutes(depISO: depISO, arrISO: arrISO)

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
            departureTerminal: depRow?.depTerminal,
            arrivalTerminal: arrRow?.arrTerminal,
            gate: depRow?.gate,
            status: statusText(row: statusRow),
            dataSource: "Ücretsiz FIDS",
            scheduledDepartureISO: depISO,
            scheduledArrivalISO: arrISO,
            estimatedDepartureISO: departureIsEstimate
                ? nil
                : estimateISO(scheduled: depRow?.schedTs, operational: depRow?.ts),
            estimatedArrivalISO: arrivalIsEstimate
                ? nil
                : estimateISO(scheduled: arrRow?.schedTs, operational: arrRow?.ts),
            departureDelayMinutes: departureIsEstimate ? nil : delayMinutes(delaySeconds: depRow?.delayS),
            arrivalDelayMinutes: arrivalIsEstimate ? nil : delayMinutes(delaySeconds: arrRow?.delayS),
            arrivalGate: arrRow?.gate,
            baggageBelt: arrRow?.baggageBelt,
            aircraftType: depRow?.aircraftType ?? arrRow?.aircraftType,
            aircraftRegistration: depRow?.reg ?? arrRow?.reg,
            callsign: depRow?.callsign ?? arrRow?.callsign,
            statusDetail: statusRow.statusTextEn?.nilIfBlank ?? statusRow.statusText?.nilIfBlank,
            flightStage: statusRow.flightStage,
            delayStatus: statusRow.delayStatus,
            codeshareNumbers: nil,
            arrivalIsEstimate: arrivalIsEstimate,
            departureIsEstimate: departureIsEstimate
        )
    }

    static func pickerCalendarDayKey(_ date: Date) -> String {
        let cal = Calendar.current
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func originLocalDayKey(iso: String, timeZone: TimeZone) -> String {
        guard let date = parseISO(iso) else { return "" }
        return localDayKey(date, timeZone: timeZone)
    }

    static func legKey(flightNumber: String, departureISO: String, originTZ: TimeZone) -> String {
        "\(flightNumber.uppercased())|\(originLocalDayKey(iso: departureISO, timeZone: originTZ))"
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

    /// `before=0` shifts the 120-row window forward on future search days; today keeps a short past lookback.
    static func boardBeforeParameter(for selectedDate: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(selectedDate) {
            return "5"
        }
        return "0"
    }

    static func localDayKey(_ date: Date, timeZone: TimeZone) -> String {
        var cal = Calendar.current
        cal.timeZone = timeZone
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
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
            return "İstek sınırına ulaşıldı; bir dakika sonra yenileyin."
        case .httpStatus:
            return "Uçuş listesi alınamadı."
        }
    }
}

struct BoardResponse: Decodable {
    let rows: [BoardRow]
}

struct BoardRow: Decodable {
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