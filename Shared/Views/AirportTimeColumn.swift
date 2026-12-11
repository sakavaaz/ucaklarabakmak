import SwiftUI

struct AirportTimeColumn: View {
    let iata: String
    let time: String
    var secondaryTime: String?
    var footnote: String?
    var dayBadge: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Text(time)
                    .font(.title3.bold().monospacedDigit())
                if let dayBadge {
                    Text(dayBadge)
                        .font(.caption2.bold())
                        .foregroundStyle(.orange)
                }
            }
            if let secondaryTime {
                Text("Güncel \(secondaryTime)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            if let footnote {
                Text(footnote)
                    .font(.caption2)
                    .foregroundStyle(.orange)
            }
            Text(FlightPresentation.airportLocalCaption(iata: iata))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}