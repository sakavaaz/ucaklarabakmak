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
                    VStack(alignment: .leading) {
                        Text(context.attributes.flightNumber)
                            .font(.headline.monospacedDigit())
                        Text(context.attributes.originIATA)
                            .font(.caption2)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing) {
                        Text(context.state.departureLocal)
                            .font(.headline.monospacedDigit())
                        Text(context.state.arrivalLocal)
                            .font(.caption.monospacedDigit())
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        if let st = context.state.status {
                            Text(st).font(.caption)
                        }
                        Spacer()
                        Text("Son güncelleme: \(LastUpdatedLabel.hhmm(context.state.lastUpdated))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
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
        VStack(alignment: .leading, spacing: 6) {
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
            HStack(spacing: 16) {
                Text("\(context.attributes.originIATA) \(context.state.departureLocal)")
                Image(systemName: "arrow.right")
                Text("\(context.attributes.destinationIATA) \(context.state.arrivalLocal)")
            }
            .font(.subheadline.monospacedDigit())
            HStack(spacing: 12) {
                if let t = context.state.originTempC {
                    Label("\(t)°", systemImage: "thermometer.medium")
                        .font(.caption)
                }
                if let g = context.state.gate {
                    Label(g, systemImage: "door.left.hand.open")
                        .font(.caption)
                }
                Spacer()
                Text("Son güncelleme: \(LastUpdatedLabel.hhmm(context.state.lastUpdated))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}