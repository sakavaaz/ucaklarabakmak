import SwiftUI

struct LastUpdatedLabel: View {
    let date: Date?

    var body: some View {
        if let date {
            Text("Son güncelleme: \(Self.hhmm(date))")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    static func hhmm(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.timeZone = .current
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }
}

struct WeatherRowView: View {
    let airportIATA: String
    let label: String
    let weather: AirportWeather

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: WeatherPresentation.symbolName(for: weather.weatherCode))
                .symbolRenderingMode(.multicolor)
                .font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(label) · \(airportIATA)")
                    .font(.caption.weight(.semibold))
                Text("\(Int(weather.temperatureC.rounded()))°C · rüzgâr \(Int(weather.windKmh.rounded())) km/s")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if weather.precipitationMm > 0.05 {
                    Text("Yağış \(String(format: "%.1f", weather.precipitationMm)) mm (\(weather.localHour))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Saat \(weather.localHour) (planlanan)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }
}

struct WeatherCompactView: View {
    let iata: String
    let weather: AirportWeather

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: WeatherPresentation.symbolName(for: weather.weatherCode))
                .font(.caption2)
            Text(iata)
                .font(.caption2.weight(.medium))
            Text("\(Int(weather.temperatureC.rounded()))°")
                .font(.caption2.monospacedDigit())
        }
        .foregroundStyle(.secondary)
    }
}