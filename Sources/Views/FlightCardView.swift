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
                    AirportTimeColumn(
                        iata: flight.originIATA,
                        time: flight.scheduledDepartureAtOrigin(),
                        secondaryTime: {
                            let e = flight.estimatedDepartureAtOrigin()
                            return e != flight.scheduledDepartureAtOrigin() ? e : nil
                        }(),
                        footnote: flight.departureScheduleFootnote()
                    )

                    Image(systemName: "airplane")
                        .font(.caption)
                        .foregroundStyle(.tertiary)

                    AirportTimeColumn(
                        iata: flight.destinationIATA,
                        time: flight.scheduledArrivalAtDestination(),
                        secondaryTime: {
                            let e = flight.estimatedArrivalAtDestination()
                            return e != flight.scheduledArrivalAtDestination() ? e : nil
                        }(),
                        footnote: flight.arrivalScheduleFootnote(),
                        dayBadge: flight.arrivalDayOffsetBadge()
                    )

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