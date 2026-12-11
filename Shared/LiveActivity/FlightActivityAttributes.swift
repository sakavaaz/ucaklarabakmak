import ActivityKit
import Foundation

struct FlightActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var status: String?
        var departureLocal: String
        var arrivalLocal: String
        var departureLabel: String
        var arrivalLabel: String
        var gate: String?
        var departureTerminal: String?
        var arrivalGate: String?
        var baggageBelt: String?
        var delayMinutes: Int?
        var aircraftType: String?
        var aircraftRegistration: String?
        var progressFraction: Double?
        var lastUpdated: Date
        var originTempC: Int?
        var destTempC: Int?
    }

    var flightRecordID: String
    var flightNumber: String
    var airlineName: String
    var originIATA: String
    var destinationIATA: String
}