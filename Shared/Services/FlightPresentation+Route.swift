import CoreLocation
import Foundation

extension FlightPresentation {
    static func localTimeLabel(iso: String?, timeZone: TimeZone, fallback: String) -> String {
        guard let hm = hm(iso: iso, timeZone: timeZone) else { return fallback }
        let abbr = timeZone.abbreviation(for: Date()) ?? timeZone.identifier
        return "\(hm) (\(abbr))"
    }

    /// 0…1 elapsed between scheduled/estimated departure and arrival (wall-clock).
    static func elapsedProgressFraction(
        departureISO: String?,
        arrivalISO: String?,
        now: Date = .now
    ) -> Double? {
        let depISO = departureISO
        let arrISO = arrivalISO
        guard let dep = depISO.flatMap(parseISO), let arr = arrISO.flatMap(parseISO), arr > dep else {
            return nil
        }
        let total = arr.timeIntervalSince(dep)
        guard total > 60 else { return nil }
        let elapsed = now.timeIntervalSince(dep)
        if elapsed <= 0 { return 0 }
        if elapsed >= total { return 1 }
        return elapsed / total
    }

    static func progressFraction(flight: Flight, now: Date = .now) -> Double? {
        if let elapsed = elapsedProgressFraction(
            departureISO: flight.estimatedDepartureISO ?? flight.scheduledDepartureISO,
            arrivalISO: flight.estimatedArrivalISO ?? flight.scheduledArrivalISO,
            now: now
        ) {
            return elapsed
        }
        return progressFraction(stage: flight.flightStage)
    }

    static func greatCircleCoordinates(from: Airport, to: Airport, steps: Int = 48) -> [CLLocationCoordinate2D] {
        let φ1 = from.lat * .pi / 180
        let λ1 = from.lon * .pi / 180
        let φ2 = to.lat * .pi / 180
        let λ2 = to.lon * .pi / 180
        let Δσ = 2 * asin(sqrt(
            pow(sin((φ2 - φ1) / 2), 2) + cos(φ1) * cos(φ2) * pow(sin((λ2 - λ1) / 2), 2)
        ))
        guard Δσ > 1e-9 else {
            return [CLLocationCoordinate2D(latitude: from.lat, longitude: from.lon)]
        }
        var out: [CLLocationCoordinate2D] = []
        for i in 0...steps {
            let f = Double(i) / Double(steps)
            let A = sin((1 - f) * Δσ) / sin(Δσ)
            let B = sin(f * Δσ) / sin(Δσ)
            let x = A * cos(φ1) * cos(λ1) + B * cos(φ2) * cos(λ2)
            let y = A * cos(φ1) * sin(λ1) + B * cos(φ2) * sin(λ2)
            let z = A * sin(φ1) + B * sin(φ2)
            let φ = atan2(z, sqrt(x * x + y * y))
            let λ = atan2(y, x)
            out.append(CLLocationCoordinate2D(latitude: φ * 180 / .pi, longitude: λ * 180 / .pi))
        }
        return out
    }

    static func greatCirclePoint(from: Airport, to: Airport, fraction: Double) -> CLLocationCoordinate2D {
        let coords = greatCircleCoordinates(from: from, to: to, steps: 64)
        let idx = min(max(Int((fraction * Double(coords.count - 1)).rounded()), 0), coords.count - 1)
        return coords[idx]
    }
}