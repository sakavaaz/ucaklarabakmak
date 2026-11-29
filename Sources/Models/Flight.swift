import Foundation

struct Flight: Identifiable, Equatable {
    let id: String
    let flightNumber: String
    let airlineName: String
    let departureLocal: String
    let arrivalLocal: String
    let status: String?
}

struct FlightQuery {
    static let originIATA = "ESB"
    static let destinationIATA = "STR"
    static let localDate = "2026-12-12"
    static let routeTitle = "Ankara Esenboğa (ESB) → Stuttgart (STR)"
    static let displayDate = "12 Aralık 2026"
}

enum FlightLoadState: Equatable {
    case idle
    case loading
    case loaded([Flight])
    case empty(reason: String)
    case failed(message: String)
}