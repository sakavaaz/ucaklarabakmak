import AppIntents

struct TrackFlightIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Uçuş izle"
    static var description = IntentDescription("Kalkış, varış ve isteğe bağlı uçuş numarası.")

    @Parameter(title: "Kalkış (IATA)", default: "ESB")
    var origin: String

    @Parameter(title: "Varış (IATA)", default: "STR")
    var destination: String

    @Parameter(title: "Uçuş numarası", default: "")
    var flightNumber: String

    @Parameter(title: "Gidiş tarihi")
    var travelDate: Date?

    init() {
        origin = "ESB"
        destination = "STR"
        flightNumber = ""
        travelDate = nil
    }

    func normalizedFlightNumber() -> String? {
        let t = flightNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t.uppercased()
    }

    func travelDay() -> Date {
        if let travelDate {
            return Calendar.current.startOfDay(for: travelDate)
        }
        return Calendar.current.startOfDay(for: Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date())
    }
}