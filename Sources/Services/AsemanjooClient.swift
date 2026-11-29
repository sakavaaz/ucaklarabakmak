import Foundation

/// Ücretsiz, anahtarsız uçuş programı / FIDS — https://asemanjoo.ir/en/data/api
struct AsemanjooClient {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchESBSTR(on calendarDay: Date) async throws -> [Flight] {
        let afterHours = Self.hoursAfter(for: calendarDay)
        let dayKey = Self.localDayKey(calendarDay, timeZone: Self.istanbul)

        async let esbDep = fetchBoard(iata: RouteConfig.originIATA, kind: "dep", afterHours: afterHours)
        async let esbArr = fetchBoard(iata: RouteConfig.originIATA, kind: "arr", afterHours: afterHours)
        async let strDep = fetchBoard(iata: RouteConfig.destinationIATA, kind: "dep", afterHours: afterHours)
        async let strArr = fetchBoard(iata: RouteConfig.destinationIATA, kind: "arr", afterHours: afterHours)

        let boards = try await esbDep + esbArr + strDep + strArr
        return Self.mergeFlights(rows: boards, selectedDay: dayKey)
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
        if http.statusCode == 429 {
            throw AsemanjooError.rateLimited
        }
        guard (200 ..< 300).contains(http.statusCode) else {
            throw AsemanjooError.httpStatus(http.statusCode)
        }

        let decoded = try JSONDecoder().decode(BoardResponse.self, from: data)
        return decoded.rows
    }

    private struct LegAccumulator {
        var esbDep: BoardRow?
        var strArr: BoardRow?
        var strDep: BoardRow?
        var esbArr: BoardRow?
        var fallback: BoardRow?
    }

    private static func mergeFlights(rows: [BoardRow], selectedDay: String) -> [Flight] {
        var byKey: [String: LegAccumulator] = [:]

        for row in rows {
            let pair = (row.orig?.uppercased(), row.dest?.uppercased())
            guard let sched = row.schedTs else { continue }

            let dir: RouteDirection?
            if pair == (RouteConfig.originIATA, RouteConfig.destinationIATA) {
                dir = .esbToStr
            } else if pair == (RouteConfig.destinationIATA, RouteConfig.originIATA) {
                dir = .strToEsb
            } else {
                dir = nil
            }
            guard let dir else { continue }

            let dayOK: Bool
            switch dir {
            case .esbToStr:
                dayOK = localDayKeyFromISO(sched, timeZone: istanbul) == selectedDay
                    || localDayKeyFromISO(sched, timeZone: berlin) == selectedDay
            case .strToEsb:
                dayOK = localDayKeyFromISO(sched, timeZone: berlin) == selectedDay
                    || localDayKeyFromISO(sched, timeZone: istanbul) == selectedDay
            }
            guard dayOK else { continue }

            let fn = row.flightNumber ?? "?"
            let key = "\(fn)-\(dir.rawValue)"
            var acc = byKey[key] ?? LegAccumulator()
            acc.fallback = acc.fallback ?? row

            if row.orig == RouteConfig.originIATA, row.dest == RouteConfig.destinationIATA {
                if acc.esbDep == nil { acc.esbDep = row }
                if acc.strArr == nil { acc.strArr = row }
            } else {
                if acc.strDep == nil { acc.strDep = row }
                if acc.esbArr == nil { acc.esbArr = row }
            }
            byKey[key] = acc
        }

        let flights: [Flight] = byKey.compactMap { key, acc in
            let dir: RouteDirection = key.hasSuffix(RouteDirection.esbToStr.rawValue) ? .esbToStr : .strToEsb
            let statusRow = acc.esbDep ?? acc.strArr ?? acc.strDep ?? acc.esbArr ?? acc.fallback

            var dep: String = "—"
            var arr: String = "—"
            switch dir {
            case .esbToStr:
                dep = hm(acc.esbDep?.schedTs, tz: istanbul)
                arr = hm(acc.strArr?.schedTs, tz: berlin)
                if dep == "—", let fallback = acc.strArr?.schedTs, arr != "—" {
                    // Varış kartından yalnızca iniş saati biliniyor.
                    _ = fallback
                }
                if arr == "—", acc.esbDep != nil {
                    arr = hm(acc.esbDep?.schedTs, tz: berlin)
                }
            case .strToEsb:
                dep = hm(acc.strDep?.schedTs, tz: berlin)
                arr = hm(acc.esbArr?.schedTs, tz: istanbul)
                if arr == "—", acc.strDep != nil {
                    arr = hm(acc.strDep?.schedTs, tz: istanbul)
                }
            }

            guard let statusRow else { return nil }
            return Flight(
                id: "\(key)-\(selectedDay)",
                flightNumber: statusRow.flightNumber ?? "—",
                airlineName: statusRow.airlineEn ?? statusRow.airlineFa ?? "—",
                departureLocal: dep,
                arrivalLocal: arr,
                status: statusText(row: statusRow),
                direction: dir
            )
        }

        return flights.sorted { lhs, rhs in
            if lhs.direction != rhs.direction { return lhs.direction == .esbToStr }
            return lhs.departureLocal < rhs.departureLocal
        }
    }

    private static func hm(_ iso: String?, tz: TimeZone) -> String {
        guard let iso, let date = parseISO(iso) else { return "—" }
        return formatHM(date, timeZone: tz)
    }

    private static func statusText(row: BoardRow) -> String? {
        if let stage = row.flightStage, !stage.isEmpty, stage != "SCHEDULED" {
            let mapped = Self.turkishStatus(stage: stage, delay: row.delayStatus)
            if let mapped { return mapped }
        }
        if let delay = row.delayStatus, !delay.isEmpty {
            switch delay.uppercased() {
            case "GREEN": return "Zamanında"
            case "YELLOW": return "Hafif gecikme"
            case "RED": return "Gecikme"
            default: return delay
            }
        }
        if row.source == "schedule" { return "Planlanan" }
        return row.flightStage == "SCHEDULED" ? "Planlanan" : nil
    }

    private static func turkishStatus(stage: String, delay: String?) -> String? {
        switch stage.uppercased() {
        case "ON_GROUND", "TAXIING": return "Yer operasyonu"
        case "DEPARTED", "EN_ROUTE": return "Havada"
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
        let interval = endOfDay.timeIntervalSince(Date())
        let hours = Int(ceil(interval / 3600))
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
        let withFrac = ISO8601DateFormatter()
        withFrac.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = withFrac.date(from: iso) { return d }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        return plain.date(from: iso)
    }

    private static func formatHM(_ date: Date, timeZone: TimeZone) -> String {
        let f = DateFormatter()
        f.timeZone = timeZone
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    static let istanbul = TimeZone(identifier: "Europe/Istanbul")!
    static let berlin = TimeZone(identifier: "Europe/Berlin")!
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
    let orig: String?
    let dest: String?
    let flightStage: String?
    let delayStatus: String?
    let source: String?

    enum CodingKeys: String, CodingKey {
        case flightNumber = "flight_number"
        case airlineEn = "airline_en"
        case airlineFa = "airline_fa"
        case schedTs = "sched_ts"
        case orig
        case dest
        case flightStage = "flight_stage"
        case delayStatus = "delay_status"
        case source
    }
}