import ActivityKit
import Foundation

@MainActor
enum FlightLiveActivityManager {
    private static var current: Activity<FlightActivityAttributes>?

    static var isSupported: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    static func startOrUpdate(
        flight: Flight,
        originWeather: AirportWeather?,
        destWeather: AirportWeather?,
        updatedAt: Date = .now
    ) {
        guard isSupported else { return }
        let state = contentState(flight: flight, originWeather: originWeather, destWeather: destWeather, updatedAt: updatedAt)
        if let current {
            Task { await current.update(ActivityContent(state: state, staleDate: nil)) }
            return
        }
        let attributes = FlightActivityAttributes(
            flightNumber: flight.flightNumber,
            airlineName: flight.airlineName,
            originIATA: flight.originIATA,
            destinationIATA: flight.destinationIATA
        )
        do {
            current = try Activity.request(
                attributes: attributes,
                content: ActivityContent(state: state, staleDate: nil),
                pushType: nil
            )
        } catch {
            current = nil
        }
    }

    static func end() {
        guard let current else { return }
        Task {
            await current.end(nil, dismissalPolicy: .immediate)
        }
        self.current = nil
    }

    private static func contentState(
        flight: Flight,
        originWeather: AirportWeather?,
        destWeather: AirportWeather?,
        updatedAt: Date
    ) -> FlightActivityAttributes.ContentState {
        FlightActivityAttributes.ContentState(
            status: flight.status,
            departureLocal: flight.departureLocal,
            arrivalLocal: flight.arrivalLocal,
            gate: flight.gate,
            lastUpdated: updatedAt,
            originTempC: originWeather.map { Int($0.temperatureC.rounded()) },
            destTempC: destWeather.map { Int($0.temperatureC.rounded()) }
        )
    }
}