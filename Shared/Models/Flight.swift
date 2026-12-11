import Foundation

struct Airport: Identifiable, Codable, Equatable, Hashable {
    let iata: String
    let icao: String?
    let name: String
    let city: String
    let country: String
    let tz: String
    let lat: Double
    let lon: Double

    var id: String { iata }

    var displayTitle: String { "\(city) (\(iata))" }
    var displaySubtitle: String { "\(name) · \(country)" }

    var timeZone: TimeZone {
        TimeZone(identifier: tz) ?? .current
    }
}

enum TripMode: String, Codable, CaseIterable {
    case oneWay
    case roundTrip

    var label: String {
        switch self {
        case .oneWay: return "Tek yön"
        case .roundTrip: return "Gidiş-dönüş"
        }
    }
}

struct Flight: Identifiable, Equatable, Hashable {
    let id: String
    let flightNumber: String
    let airlineName: String
    let airlineIATA: String?
    let originIATA: String
    let destinationIATA: String
    let departureLocal: String
    let arrivalLocal: String
    let durationMinutes: Int?
    let departureTerminal: String?
    let arrivalTerminal: String?
    let gate: String?
    let status: String?
    let dataSource: String
    let scheduledDepartureISO: String?
    let scheduledArrivalISO: String?
    /// Asemanjoo `ts` when it differs from `sched_ts`; AeroDataBox `revisedTime.local` when present.
    let estimatedDepartureISO: String?
    let estimatedArrivalISO: String?
    /// Whole-minute delay vs schedule at departure/arrival station when the API exposes it.
    let departureDelayMinutes: Int?
    let arrivalDelayMinutes: Int?
    let arrivalGate: String?
    let baggageBelt: String?
    let aircraftType: String?
    let aircraftRegistration: String?
    let callsign: String?
    let statusDetail: String?
    let flightStage: String?
    let delayStatus: String?
    let codeshareNumbers: [String]?
    /// Varış saati rota tahminiyle üretildi (varış panosu yok).
    let arrivalIsEstimate: Bool
    /// Kalkış saati rota tahminiyle üretildi (kalkış panosu yok).
    let departureIsEstimate: Bool
}

extension Flight {
    private var originTimeZone: TimeZone {
        AirportCatalog.airport(for: originIATA)?.timeZone ?? .current
    }

    private var destinationTimeZone: TimeZone {
        AirportCatalog.airport(for: destinationIATA)?.timeZone ?? .current
    }

    func scheduledDepartureAtOrigin() -> String {
        FlightScheduleLogic.localHM(iso: scheduledDepartureISO, timeZone: originTimeZone) ?? departureLocal
    }

    func estimatedDepartureAtOrigin() -> String? {
        FlightScheduleLogic.localHM(iso: estimatedDepartureISO, timeZone: originTimeZone)
    }

    func scheduledArrivalAtDestination() -> String {
        FlightScheduleLogic.localHM(iso: scheduledArrivalISO, timeZone: destinationTimeZone) ?? arrivalLocal
    }

    func estimatedArrivalAtDestination() -> String? {
        guard !arrivalIsEstimate else { return nil }
        return FlightScheduleLogic.localHM(iso: estimatedArrivalISO, timeZone: destinationTimeZone)
    }

    func departureTimeAtOrigin() -> String {
        estimatedDepartureAtOrigin() ?? scheduledDepartureAtOrigin()
    }

    func arrivalTimeAtDestination() -> String {
        scheduledArrivalAtDestination()
    }

    func arrivalScheduleFootnote() -> String? {
        arrivalIsEstimate ? "Tahmini varış" : nil
    }

    func departureScheduleFootnote() -> String? {
        departureIsEstimate ? "Tahmini kalkış" : nil
    }

    func effectiveArrivalDelayMinutes() -> Int? {
        arrivalIsEstimate ? nil : arrivalDelayMinutes
    }

    func effectiveDepartureDelayMinutes() -> Int? {
        departureIsEstimate ? nil : departureDelayMinutes
    }

    func arrivalDayOffsetBadge() -> String? {
        FlightPresentation.arrivalDayOffsetBadge(
            departureISO: scheduledDepartureISO,
            arrivalISO: scheduledArrivalISO,
            originIATA: originIATA,
            destinationIATA: destinationIATA
        )
    }
}

struct FlightSearchCriteria: Equatable {
    var originIATA: String = "ESB"
    var destinationIATA: String = "STR"
    var tripMode: TripMode = .oneWay
    var outboundDate: Date = FlightSearchCriteria.defaultOutbound
    var returnDate: Date = FlightSearchCriteria.defaultReturn

    static var defaultOutbound: Date {
        let cal = Calendar.current
        return cal.startOfDay(for: cal.date(byAdding: .day, value: 1, to: Date()) ?? Date())
    }

    static var defaultReturn: Date {
        let cal = Calendar.current
        return cal.startOfDay(for: cal.date(byAdding: .day, value: 7, to: defaultOutbound) ?? Date())
    }

    func legDate(isReturn: Bool) -> Date {
        isReturn ? returnDate : outboundDate
    }
}

struct TripFlights: Equatable {
    var outbound: [Flight] = []
    var inbound: [Flight] = []
}

enum FlightLoadState: Equatable {
    case idle
    case loading
    case loaded(TripFlights)
    case empty(reason: String)
    case failed(message: String)
}

enum FlightPresentation {
    static func hm(iso: String?, timeZone: TimeZone) -> String? {
        guard let iso, let date = parseISO(iso) else { return nil }
        let f = DateFormatter()
        f.timeZone = timeZone
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    static func parseISO(_ iso: String) -> Date? {
        let normalized = iso.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "T")
        let withFrac = ISO8601DateFormatter()
        withFrac.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = withFrac.date(from: normalized) { return d }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        if let d = plain.date(from: normalized) { return d }
        return plain.date(from: iso)
    }

    /// UI progress from a live ops stage string (not interpolated between times).
    static func progressFraction(stage: String?) -> Double? {
        guard let stage else { return nil }
        switch stage.uppercased() {
        case "SCHEDULED": return 0.05
        case "ON_GROUND", "TAXIING": return 0.2
        case "DEPARTED", "EN_ROUTE", "AIRBORNE": return 0.55
        case "LANDED": return 1
        default: return nil
        }
    }
}