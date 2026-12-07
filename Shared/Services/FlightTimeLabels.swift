import Foundation

extension FlightPresentation {
    static func airportLocalCaption(iata: String) -> String {
        if let ap = AirportCatalog.airport(for: iata) {
            return "\(ap.city) yerel"
        }
        return "\(iata) yerel"
    }

    static func arrivalDayOffsetBadge(
        departureISO: String?,
        arrivalISO: String?,
        originIATA: String,
        destinationIATA: String
    ) -> String? {
        guard let depISO = departureISO, let arrISO = arrivalISO,
              let dep = parseISO(depISO), let arr = parseISO(arrISO) else { return nil }
        let oTZ = AirportCatalog.airport(for: originIATA)?.timeZone ?? .current
        let dTZ = AirportCatalog.airport(for: destinationIATA)?.timeZone ?? .current
        var oCal = Calendar.current
        oCal.timeZone = oTZ
        var dCal = Calendar.current
        dCal.timeZone = dTZ
        let depYmd = dayKey(dep, calendar: oCal)
        let arrYmd = dayKey(arr, calendar: dCal)
        if arrYmd > depYmd { return "+1" }
        return nil
    }

    private static func dayKey(_ date: Date, calendar: Calendar) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func delayDisplayText(minutes: Int?) -> String? {
        guard let minutes, minutes != 0 else { return nil }
        if minutes > 0 { return "+\(minutes) dk" }
        return "\(abs(minutes)) dk erken"
    }
}