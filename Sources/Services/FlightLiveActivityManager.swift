import ActivityKit
import Foundation

@MainActor
enum FlightLiveActivityManager {
    private static var activities: [String: Activity<FlightActivityAttributes>] = [:]

    static var isSupported: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    static func isActive(flightID: String) -> Bool {
        activities[flightID] != nil
    }

    static func startOrUpdate(
        flightID: String,
        flight: Flight,
        originWeather: AirportWeather?,
        destWeather: AirportWeather?,
        updatedAt: Date = .now
    ) {
        guard isSupported else { return }
        let state = contentState(flight: flight, originWeather: originWeather, destWeather: destWeather, updatedAt: updatedAt)
        if let existing = activities[flightID] {
            Task { await existing.update(ActivityContent(state: state, staleDate: nil)) }
            return
        }
        let attributes = FlightActivityAttributes(
            flightNumber: flight.flightNumber,
            airlineName: flight.airlineName,
            originIATA: flight.originIATA,
            destinationIATA: flight.destinationIATA
        )
        do {
            let activity = try Activity.request(
                attributes: attributes,
                content: ActivityContent(state: state, staleDate: nil),
                pushType: nil
            )
            activities[flightID] = activity
        } catch {
            activities.removeValue(forKey: flightID)
        }
    }

    static func end(flightID: String) {
        guard let activity = activities.removeValue(forKey: flightID) else { return }
        Task { await activity.end(nil, dismissalPolicy: .immediate) }
    }

    static func endAll() {
        for (id, activity) in activities {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
            activities.removeValue(forKey: id)
        }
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