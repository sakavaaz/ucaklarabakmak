import Foundation

struct Airport: Identifiable, Codable, Equatable, Hashable {
    let iata: String
    let icao: String?
    let name: String
    let city: String
    let country: String
    let tz: String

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