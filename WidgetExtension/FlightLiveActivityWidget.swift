import ActivityKit
import SwiftUI
import WidgetKit

struct FlightLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FlightActivityAttributes.self) { context in
            lockScreen(context: context)
                .padding(12)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.attributes.flightNumber)
                            .font(.headline.monospacedDigit())
                        Text(context.attributes.airlineName)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(context.state.departureLabel)
                            .font(.caption2)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(context.state.departureLocal)
                            .font(.headline.monospacedDigit())
                        Text(context.state.arrivalLocal)
                            .font(.caption.monospacedDigit())
                        Text(context.state.arrivalLabel)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    if let p = context.state.progressFraction {
                        FlightProgressBar(fraction: p)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    opsRow(context: context.state)
                    Text("Son güncelleme: \(LastUpdatedLabel.hhmm(context.state.lastUpdated))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            } compactLeading: {
                Text(context.attributes.originIATA)
                    .font(.caption2.bold())
            } compactTrailing: {
                Text(context.state.departureLocal)
                    .font(.caption.monospacedDigit())
            } minimal: {
                Image(systemName: "airplane")
            }
        }
    }

    private func lockScreen(context: ActivityViewContext<FlightActivityAttributes>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(context.attributes.airlineName) · \(context.attributes.flightNumber)")
                    .font(.headline)
                Spacer()
                if let st = context.state.status {
                    Text(st)
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.quaternary, in: Capsule())
                }
            }
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(context.state.departureLocal)
                        .font(.title3.bold().monospacedDigit())
                    Text(context.state.departureLabel)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Image(systemName: "arrow.right")
                VStack(alignment: .leading, spacing: 0) {
                    Text(context.state.arrivalLocal)
                        .font(.title3.bold().monospacedDigit())
                    Text(context.state.arrivalLabel)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            if let p = context.state.progressFraction {
                FlightProgressBar(fraction: p)
            }
            opsRow(context: context.state)
            HStack(spacing: 12) {
                if let t = context.state.originTempC {
                    Label("\(t)°", systemImage: "thermometer.medium")
                        .font(.caption)
                }
                Spacer()
                Text("Son güncelleme: \(LastUpdatedLabel.hhmm(context.state.lastUpdated))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func opsRow(context: FlightActivityAttributes.ContentState) -> some View {
        HStack(spacing: 10) {
            if let term = context.departureTerminal {
                Label("T\(term)", systemImage: "building.2")
                    .font(.caption2)
            }
            if let gate = context.gate {
                Label("Kapı \(gate)", systemImage: "door.left.hand.open")
                    .font(.caption2)
            }
            if let belt = context.baggageBelt {
                Label("Bagaj \(belt)", systemImage: "suitcase")
                    .font(.caption2)
            }
            if let text = FlightPresentation.delayDisplayText(minutes: context.delayMinutes) {
                Text(text)
                    .font(.caption2)
                    .foregroundStyle((context.delayMinutes ?? 0) > 0 ? .orange : .secondary)
            }
            if let type = context.aircraftType {
                Text(type)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if let reg = context.aircraftRegistration {
                Text(reg)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }
}