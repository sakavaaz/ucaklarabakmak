import ActivityKit
import Foundation

struct FlightActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var status: String?
        var departureLocal: String
        var arrivalLocal: String
        var gate: String?
        var lastUpdated: Date
        var originTempC: Int?
        var destTempC: Int?
    }

    var flightNumber: String
    var airlineName: String
    var originIATA: String
    var destinationIATA: String
}