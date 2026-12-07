import Foundation

/// Departure/arrival wall times in each airport's local zone — never cross-convert instants.
enum FlightScheduleLogic {
    static let cruiseSpeedKmh = 800.0
    static let arrivalTaxiMinutes = 20

    static func greatCircleDistanceKm(from: Airport, to: Airport) -> Double {
        let earthRadiusKm = 6371.0
        let φ1 = from.lat * .pi / 180
        let φ2 = to.lat * .pi / 180
        let Δφ = (to.lat - from.lat) * .pi / 180
        let Δλ = (to.lon - from.lon) * .pi / 180
        let a = sin(Δφ / 2) * sin(Δφ / 2)
            + cos(φ1) * cos(φ2) * sin(Δλ / 2) * sin(Δλ / 2)
        let c = 2 * atan2(sqrt(a), sqrt(1 - a))
        return earthRadiusKm * c
    }

    static func estimateArrivalDate(departure: Date, from: Airport, to: Airport) -> Date {
        let km = greatCircleDistanceKm(from: from, to: to)
        let cruiseSeconds = (km / cruiseSpeedKmh) * 3600
        let blockSeconds = cruiseSeconds + Double(arrivalTaxiMinutes * 60)
        return departure.addingTimeInterval(blockSeconds)
    }

    static func estimateDepartureDate(arrival: Date, from: Airport, to: Airport) -> Date {
        let km = greatCircleDistanceKm(from: from, to: to)
        let cruiseSeconds = (km / cruiseSpeedKmh) * 3600
        let blockSeconds = cruiseSeconds + Double(arrivalTaxiMinutes * 60)
        return arrival.addingTimeInterval(-blockSeconds)
    }

    static func formatISO(_ date: Date) -> String {
        let withFrac = ISO8601DateFormatter()
        withFrac.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return withFrac.string(from: date)
    }

    static func localHM(iso: String?, timeZone: TimeZone) -> String? {
        FlightPresentation.hm(iso: iso, timeZone: timeZone)
    }
}