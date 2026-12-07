import ActivityKit
import Foundation

@MainActor
enum FlightLiveActivityManager {
    private static var activities: [String: Activity<FlightActivityAttributes>] = [:]
    private static var didRebuildCache = false

    static var isSupported: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    static func isActive(flightID: String) -> Bool {
        rebuildCacheIfNeeded()
        return activities[flightID] != nil
    }

    static func startOrUpdate(
        flightID: String,
        flight: Flight,
        originWeather: AirportWeather?,
        destWeather: AirportWeather?,
        updatedAt: Date = .now
    ) {
        guard isSupported else { return }
        rebuildCacheIfNeeded()
        let state = contentState(flight: flight, originWeather: originWeather, destWeather: destWeather, updatedAt: updatedAt)
        let stale = Calendar.current.date(byAdding: .minute, value: 45, to: updatedAt)
        if let existing = activities[flightID] {
            Task { await existing.update(ActivityContent(state: state, staleDate: stale)) }
            return
        }
        let attributes = FlightActivityAttributes(
            flightRecordID: flightID,
            flightNumber: flight.flightNumber,
            airlineName: flight.airlineName,
            originIATA: flight.originIATA,
            destinationIATA: flight.destinationIATA
        )
        do {
            let activity = try Activity.request(
                attributes: attributes,
                content: ActivityContent(state: state, staleDate: stale),
                pushType: nil
            )
            activities[flightID] = activity
        } catch {
            activities.removeValue(forKey: flightID)
        }
    }

    static func end(flightID: String) {
        rebuildCacheIfNeeded()
        guard let activity = activities.removeValue(forKey: flightID) else { return }
        Task { await activity.end(nil, dismissalPolicy: .immediate) }
    }

    static func endAll() {
        rebuildCacheIfNeeded()
        for (_, activity) in activities {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
        activities.removeAll()
    }

    private static func rebuildCacheIfNeeded() {
        guard !didRebuildCache else { return }
        didRebuildCache = true
        var map: [String: Activity<FlightActivityAttributes>] = [:]
        for activity in Activity<FlightActivityAttributes>.activities {
            map[activity.attributes.flightRecordID] = activity
        }
        activities = map
    }

    private static func contentState(
        flight: Flight,
        originWeather: AirportWeather?,
        destWeather: AirportWeather?,
        updatedAt: Date
    ) -> FlightActivityAttributes.ContentState {
        let depTime = flight.departureTimeAtOrigin()
        let arrTime = flight.arrivalTimeAtDestination()
        let delay = flight.departureDelayMinutes ?? flight.effectiveArrivalDelayMinutes()

        return FlightActivityAttributes.ContentState(
            status: flight.status,
            departureLocal: depTime,
            arrivalLocal: arrTime,
            departureLabel: FlightPresentation.airportLocalCaption(iata: flight.originIATA),
            arrivalLabel: flight.arrivalIsEstimate
                ? "\(FlightPresentation.airportLocalCaption(iata: flight.destinationIATA)) · Tahmini varış"
                : FlightPresentation.airportLocalCaption(iata: flight.destinationIATA),
            gate: flight.gate,
            departureTerminal: flight.departureTerminal,
            arrivalGate: flight.arrivalGate,
            baggageBelt: flight.baggageBelt,
            delayMinutes: delay,
            aircraftType: flight.aircraftType,
            aircraftRegistration: flight.aircraftRegistration,
            progressFraction: FlightPresentation.progressFraction(flight: flight),
            lastUpdated: updatedAt,
            originTempC: originWeather.map { Int($0.temperatureC.rounded()) },
            destTempC: destWeather.map { Int($0.temperatureC.rounded()) }
        )
    }
}