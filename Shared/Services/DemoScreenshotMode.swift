import Foundation

/// CI / simulator screenshots: `DEMO_SCREENSHOTS=1` + optional `DEMO_SCREEN=search|detail|tracked`.
enum DemoScreenshotMode {
    static var isActive: Bool {
        ProcessInfo.processInfo.environment["DEMO_SCREENSHOTS"] == "1"
            || ProcessInfo.processInfo.arguments.contains("-demo")
    }

    static var screen: String {
        if let env = ProcessInfo.processInfo.environment["DEMO_SCREEN"], !env.isEmpty {
            return env
        }
        if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-demo"),
           ProcessInfo.processInfo.arguments.count > i + 1 {
            return ProcessInfo.processInfo.arguments[i + 1]
        }
        return "search"
    }

    static var useDarkAppearance: Bool {
        ProcessInfo.processInfo.environment["DEMO_DARK"] == "1"
            || screen == "dark"
    }

    static var sampleFlights: TripFlights {
        SampleFlightsCatalog.demoTrip
    }

    static var sampleFlight: Flight {
        SampleFlightsCatalog.demoDetailFlight
    }

    static var sampleTracked: [TrackedFlightRecord] {
        SampleFlightsCatalog.demoTrackedRecords
    }
}

struct TrackedFlightRecord: Identifiable, Equatable {
    let track: TrackedFlight
    let flight: Flight
    let weather: FlightWeatherSnapshot?

    var id: String { track.id }
}

enum SampleFlightsCatalog {
    static var demoTrip: TripFlights {
        TripFlights(outbound: [demoDetailFlight, demoSecondFlight], inbound: [])
    }

    static var demoDetailFlight: Flight {
        Flight(
            id: "XQ790-ESB-STR-2026-12-02T06:10:00+03:00",
            flightNumber: "XQ790",
            airlineName: "SunExpress",
            airlineIATA: "XQ",
            originIATA: "ESB",
            destinationIATA: "STR",
            departureLocal: "06:10",
            arrivalLocal: "08:35",
            durationMinutes: 145,
            departureTerminal: "D",
            arrivalTerminal: "3",
            gate: "B12",
            status: "Planlanan",
            dataSource: "Örnek (docs/samples)",
            scheduledDepartureISO: "2026-12-02T06:10:00+03:00",
            scheduledArrivalISO: "2026-12-02T08:35:00+02:00",
            estimatedDepartureISO: nil,
            estimatedArrivalISO: nil,
            departureDelayMinutes: nil,
            arrivalDelayMinutes: nil,
            arrivalGate: nil,
            baggageBelt: "4",
            aircraftType: "B738",
            aircraftRegistration: "TC-SNY",
            callsign: "SXS790",
            statusDetail: nil,
            flightStage: "SCHEDULED",
            delayStatus: "GREEN",
            codeshareNumbers: nil,
            arrivalIsEstimate: false,
            departureIsEstimate: false
        )
    }

    static var demoSecondFlight: Flight {
        Flight(
            id: "LH1299-ESB-STR-sample",
            flightNumber: "LH1299",
            airlineName: "Lufthansa",
            airlineIATA: "LH",
            originIATA: "ESB",
            destinationIATA: "STR",
            departureLocal: "14:20",
            arrivalLocal: "16:55",
            durationMinutes: 155,
            departureTerminal: "1",
            arrivalTerminal: "3",
            gate: nil,
            status: "Hafif gecikme",
            dataSource: "Örnek (docs/samples)",
            scheduledDepartureISO: "2026-12-02T14:20:00+03:00",
            scheduledArrivalISO: "2026-12-02T16:55:00+02:00",
            estimatedDepartureISO: "2026-12-02T14:35:00+03:00",
            estimatedArrivalISO: nil,
            departureDelayMinutes: 15,
            arrivalDelayMinutes: nil,
            arrivalGate: nil,
            baggageBelt: nil,
            aircraftType: "A320",
            aircraftRegistration: nil,
            callsign: nil,
            statusDetail: nil,
            flightStage: nil,
            delayStatus: "YELLOW",
            codeshareNumbers: nil,
            arrivalIsEstimate: false,
            departureIsEstimate: false
        )
    }

    static var demoWeatherESB: AirportWeather {
        AirportWeather(temperatureC: 8, windKmh: 14, precipitationMm: 0, weatherCode: 2, localHour: "06:00")
    }

    static var demoWeatherSTR: AirportWeather {
        AirportWeather(temperatureC: 4, windKmh: 22, precipitationMm: 0.2, weatherCode: 61, localHour: "08:00")
    }

    static var demoTrackedRecords: [TrackedFlightRecord] {
        [
            TrackedFlightRecord(
                track: TrackedFlight(
                    originIATA: "ESB",
                    destinationIATA: "STR",
                    flightNumber: "XQ790",
                    outboundDate: Date(),
                    pinnedAt: Date(),
                    scheduledArrivalISO: demoDetailFlight.scheduledArrivalISO
                ),
                flight: demoDetailFlight,
                weather: FlightWeatherSnapshot(origin: demoWeatherESB, destination: demoWeatherSTR)
            ),
            TrackedFlightRecord(
                track: TrackedFlight(
                    originIATA: "ESB",
                    destinationIATA: "STR",
                    flightNumber: "LH1299",
                    outboundDate: Date(),
                    pinnedAt: Date(),
                    scheduledArrivalISO: demoSecondFlight.scheduledArrivalISO
                ),
                flight: demoSecondFlight,
                weather: FlightWeatherSnapshot(origin: demoWeatherESB, destination: demoWeatherSTR)
            ),
        ]
    }
}