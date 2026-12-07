import Foundation
import WidgetKit

@MainActor
final class TrackedFlightsViewModel: ObservableObject {
    @Published private(set) var records: [TrackedFlightRecord] = []
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    func reload() async {
        if DemoScreenshotMode.isActive {
            records = DemoScreenshotMode.sampleTracked
            lastUpdated = Date()
            return
        }

        isLoading = true
        errorMessage = nil
        var tracks = TrackedFlightStore.loadAll()
        if tracks.isEmpty {
            records = []
            lastUpdated = Date()
            isLoading = false
            return
        }

        var built: [TrackedFlightRecord] = []
        var updatedTracks: [TrackedFlight] = []
        let client = AsemanjooClient()
        let meteo = OpenMeteoClient.shared

        for track in tracks {
            do {
                var flights = try await client.fetch(
                    origin: track.originIATA,
                    destination: track.destinationIATA,
                    on: track.outboundDate
                )
                if !track.flightNumber.isEmpty {
                    flights = flights.filter {
                        $0.flightNumber.uppercased() == track.flightNumber.uppercased()
                    }
                }
                let flight = flights.first
                var weather: FlightWeatherSnapshot?
                var trackRow = track
                if let flight,
                   let oAP = AirportCatalog.airport(for: flight.originIATA),
                   let dAP = AirportCatalog.airport(for: flight.destinationIATA) {
                    async let oW = meteo.snapshot(airport: oAP, scheduledISO: flight.scheduledDepartureISO)
                    async let dW = meteo.snapshot(airport: dAP, scheduledISO: flight.scheduledArrivalISO)
                    weather = FlightWeatherSnapshot(origin: await oW, destination: await dW)
                    trackRow.scheduledArrivalISO = flight.scheduledArrivalISO ?? track.scheduledArrivalISO
                }
                updatedTracks.append(trackRow)
                let placeholder = flight ?? offlinePlaceholder(for: trackRow)
                built.append(TrackedFlightRecord(track: trackRow, flight: placeholder, weather: weather))
            } catch {
                if error is CancellationError || Task.isCancelled {
                    isLoading = false
                    return
                }
                updatedTracks.append(track)
                built.append(TrackedFlightRecord(track: track, flight: offlinePlaceholder(for: track), weather: nil))
            }
        }

        records = built
        lastUpdated = Date()
        isLoading = false
        TrackedFlightStore.saveAll(updatedTracks)
        WidgetCenter.shared.reloadTimelines(ofKind: "TrackFlightWidget")
    }

    func remove(track: TrackedFlight) {
        TrackedFlightStore.remove(id: track.id)
        records.removeAll { $0.track.id == track.id }
        WidgetCenter.shared.reloadTimelines(ofKind: "TrackFlightWidget")
    }

    private func offlinePlaceholder(for track: TrackedFlight) -> Flight {
        Flight(
            id: track.id,
            flightNumber: track.flightNumber,
            airlineName: "—",
            airlineIATA: nil,
            originIATA: track.originIATA,
            destinationIATA: track.destinationIATA,
            departureLocal: "—",
            arrivalLocal: "—",
            durationMinutes: nil,
            departureTerminal: nil,
            arrivalTerminal: nil,
            gate: nil,
            status: "Veri bekleniyor",
            dataSource: "Asemanjoo",
            scheduledDepartureISO: nil,
            scheduledArrivalISO: track.scheduledArrivalISO,
            estimatedDepartureISO: nil,
            estimatedArrivalISO: nil,
            departureDelayMinutes: nil,
            arrivalDelayMinutes: nil,
            arrivalGate: nil,
            baggageBelt: nil,
            aircraftType: nil,
            aircraftRegistration: nil,
            callsign: nil,
            statusDetail: nil,
            flightStage: nil,
            delayStatus: nil,
            codeshareNumbers: nil,
            arrivalIsEstimate: false
        )
    }
}