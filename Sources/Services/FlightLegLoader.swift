import Foundation

/// App leg fetch — AeroDataBox when Keychain key exists, otherwise ücretsiz panolar.
enum FlightLegLoader {
    static func fetch(origin: String, destination: String, on day: Date) async throws -> [Flight] {
        let originUP = origin.uppercased()
        let destUP = destination.uppercased()
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "yyyy-MM-dd"
        let isoDay = formatter.string(from: Calendar.current.startOfDay(for: day))

        if let key = KeychainHelper.loadRapidAPIKey()?.trimmingCharacters(in: .whitespacesAndNewlines), !key.isEmpty {
            return try await AeroDataBoxClient(apiKey: key).fetch(origin: originUP, destination: destUP, on: isoDay)
        }
        return try await AsemanjooClient().fetch(origin: originUP, destination: destUP, on: day)
    }
}