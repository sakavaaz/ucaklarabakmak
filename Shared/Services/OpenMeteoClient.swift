import Foundation

/// Hourly weather snapshot for one airport/time. Open-Meteo — CC BY 4.0, https://open-meteo.com/
struct AirportWeather: Codable, Equatable, Hashable {
    let temperatureC: Double
    let windKmh: Double
    let precipitationMm: Double
    let weatherCode: Int
    /// Local hour label at the airport (e.g. 14:00).
    let localHour: String
}

struct FlightWeatherSnapshot: Equatable {
    let origin: AirportWeather?
    let destination: AirportWeather?
}

actor OpenMeteoClient {
    static let shared = OpenMeteoClient()
    private var cache: [String: AirportWeather] = [:]

    func snapshot(airport: Airport, scheduledISO: String?) async -> AirportWeather? {
        guard let scheduledISO, let when = FlightPresentation.parseISO(scheduledISO) else { return nil }
        var cal = Calendar.current
        cal.timeZone = airport.timeZone
        let day = cal.dateComponents([.year, .month, .day], from: when)
        guard let y = day.year, let m = day.month, let d = day.day else { return nil }
        let dayKey = String(format: "%04d-%02d-%02d", y, m, d)
        let hour = cal.component(.hour, from: when)
        let cacheKey = "\(airport.iata)-\(dayKey)-\(hour)"
        if let hit = cache[cacheKey] { return hit }

        var url = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        url.queryItems = [
            URLQueryItem(name: "latitude", value: String(airport.lat)),
            URLQueryItem(name: "longitude", value: String(airport.lon)),
            URLQueryItem(name: "hourly", value: "temperature_2m,precipitation,weather_code,wind_speed_10m"),
            URLQueryItem(name: "start_date", value: dayKey),
            URLQueryItem(name: "end_date", value: dayKey),
            URLQueryItem(name: "timezone", value: airport.tz),
        ]
        guard let requestURL = url.url else { return nil }

        do {
            let (data, response) = try await URLSession.shared.data(from: requestURL)
            guard let http = response as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode) else { return nil }
            let decoded = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
            guard let times = decoded.hourly?.time, !times.isEmpty else { return nil }
            let idx = min(max(hour, 0), times.count - 1)
            guard let temp = decoded.hourly?.temperature2m?[idx],
                  let wind = decoded.hourly?.windSpeed10m?[idx],
                  let precip = decoded.hourly?.precipitation?[idx],
                  let code = decoded.hourly?.weatherCode?[idx] else { return nil }
            let localHour = String(format: "%02d:00", hour)
            let snap = AirportWeather(
                temperatureC: temp,
                windKmh: wind,
                precipitationMm: precip,
                weatherCode: code,
                localHour: localHour
            )
            cache[cacheKey] = snap
            return snap
        } catch {
            return nil
        }
    }
}

enum WeatherPresentation {
    static func symbolName(for code: Int) -> String {
        switch code {
        case 0: return "sun.max.fill"
        case 1, 2, 3: return "cloud.sun.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51, 53, 55, 56, 57: return "cloud.drizzle.fill"
        case 61, 63, 65, 66, 67: return "cloud.rain.fill"
        case 71, 73, 75, 77: return "snow"
        case 80, 81, 82: return "cloud.heavyrain.fill"
        case 85, 86: return "cloud.snow.fill"
        case 95, 96, 99: return "cloud.bolt.rain.fill"
        default: return "cloud.fill"
        }
    }

    static func shortLabel(tempC: Double, precipMm: Double) -> String {
        let t = Int(tempC.rounded())
        if precipMm > 0.05 {
            return "\(t)° · \(String(format: "%.1f", precipMm)) mm"
        }
        return "\(t)°"
    }
}

private struct OpenMeteoResponse: Decodable {
    let hourly: OpenMeteoHourly?
}

private struct OpenMeteoHourly: Decodable {
    let time: [String]?
    let temperature2m: [Double]?
    let precipitation: [Double]?
    let weatherCode: [Int]?
    let windSpeed10m: [Double]?

    enum CodingKeys: String, CodingKey {
        case time
        case temperature2m = "temperature_2m"
        case precipitation
        case weatherCode = "weather_code"
        case windSpeed10m = "wind_speed_10m"
    }
}