import SwiftUI

struct FlightCardView: View {
    let flight: Flight
    var weather: FlightWeatherSnapshot?

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            AirlineBadge(airlineName: flight.airlineName, code: flight.airlineIATA ?? airlineFromNumber)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(flight.airlineName)
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(flight.flightNumber)
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(flight.scheduledDepartureAtOrigin())
                            .font(.title3.bold().monospacedDigit())
                        if let est = flight.estimatedDepartureAtOrigin(), est != flight.scheduledDepartureAtOrigin() {
                            Text("Güncel \(est)")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        Text(flight.originIATA)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Image(systemName: "airplane")
                        .font(.caption)
                        .foregroundStyle(.tertiary)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(flight.scheduledArrivalAtDestination())
                            .font(.title3.bold().monospacedDigit())
                        if let foot = flight.arrivalScheduleFootnote() {
                            Text(foot)
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        } else if let est = flight.estimatedArrivalAtDestination(),
                                  est != flight.scheduledArrivalAtDestination() {
                            Text("Güncel \(est)")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        Text(flight.destinationIATA)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 0)
                    DurationLabel(minutes: flight.durationMinutes)
                }

                HStack(spacing: 8) {
                    if let term = flight.departureTerminal {
                        Label("T\(term)", systemImage: "building.2")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    if let gate = flight.gate {
                        Label(gate, systemImage: "door.left.hand.open")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    if let st = flight.status {
                        StatusChip(text: st)
                    }
                    Spacer()
                }

                if let weather {
                    HStack(spacing: 10) {
                        if let o = weather.origin {
                            WeatherCompactView(iata: flight.originIATA, weather: o)
                        }
                        if let d = weather.destination {
                            WeatherCompactView(iata: flight.destinationIATA, weather: d)
                        }
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(flight.airlineName) \(flight.flightNumber), \(flight.originIATA) \(flight.scheduledDepartureAtOrigin()) — \(flight.destinationIATA) \(flight.scheduledArrivalAtDestination())"
        )
    }

    private var airlineFromNumber: String? {
        AsemanjooClientIsolated.airlineCode(from: flight.flightNumber)
    }
}

/// Üst düzey erişim — AsemanjooClient private static’i tekrarlamamak için küçük köprü.
enum AsemanjooClientIsolated {
    static func airlineCode(from flightNumber: String) -> String? {
        let letters = flightNumber.prefix { $0.isLetter }
        let code = String(letters).uppercased()
        return code.isEmpty ? nil : String(code.prefix(3))
    }
}