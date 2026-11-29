import Foundation

struct Flight: Identifiable, Equatable {
    let id: String
    let flightNumber: String
    let airlineName: String
    let departureLocal: String
    let arrivalLocal: String
    let status: String?
    let direction: RouteDirection
}

enum RouteDirection: String, Equatable {
    case esbToStr
    case strToEsb
}

struct RouteConfig {
    static let originIATA = "ESB"
    static let destinationIATA = "STR"
    static let routeTitle = "Ankara Esenboğa (ESB) ↔ Stuttgart (STR)"
}

enum FlightLoadState: Equatable {
    case idle
    case loading
    case loaded([Flight])
    case empty(reason: String)
    case failed(message: String)
}