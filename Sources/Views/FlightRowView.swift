import SwiftUI

struct FlightRowView: View {
    let flight: Flight

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(flight.flightNumber)
                    .font(.headline)
                Spacer()
                Text(flight.direction == .esbToStr ? "ESB→STR" : "STR→ESB")
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.quaternary.opacity(0.6))
                    .clipShape(Capsule())
                if let status = flight.status, !status.isEmpty {
                    Text(status)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Text(flight.airlineName)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack {
                Label(flight.departureLocal, systemImage: "airplane.departure")
                Spacer()
                Image(systemName: "arrow.right")
                    .foregroundStyle(.tertiary)
                Spacer()
                Label(flight.arrivalLocal, systemImage: "airplane.arrival")
            }
            .font(.subheadline.monospacedDigit())
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}