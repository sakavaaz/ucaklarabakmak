import WidgetKit
import SwiftUI

struct TrackFlightEntry: TimelineEntry {
    let date: Date
    let configuration: TrackFlightIntent
    let state: WidgetFlightState
}

enum WidgetFlightState: Equatable {
    case loading
    case flight(Flight)
    case empty(String)
    case error(String)
}

struct TrackFlightProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> TrackFlightEntry {
        TrackFlightEntry(
            date: .now,
            configuration: TrackFlightIntent(),
            state: .flight(sampleFlight)
        )
    }

    func snapshot(for configuration: TrackFlightIntent, in context: Context) async -> TrackFlightEntry {
        TrackFlightEntry(date: .now, configuration: configuration, state: .loading)
    }

    func timeline(for configuration: TrackFlightIntent, in context: Context) async -> Timeline<TrackFlightEntry> {
        let now = Date()
        var state: WidgetFlightState = .loading

        let origin = configuration.origin.uppercased()
        let dest = configuration.destination.uppercased()
        let day = configuration.travelDay()

        do {
            let client = AsemanjooClient()
            var flights = try await client.fetch(origin: origin, destination: dest, on: day)
            if let fn = configuration.normalizedFlightNumber() {
                flights = flights.filter { $0.flightNumber.uppercased().contains(fn) }
            }
            if let first = flights.first {
                state = .flight(first)
            } else if configuration.normalizedFlightNumber() != nil {
                state = .empty("\(configuration.normalizedFlightNumber()!) bu tarihte bulunamadı.")
            } else {
                state = .empty("Bu rota ve tarihte ücretsiz kaynakta uçuş yok.")
            }
        } catch {
            state = .error(error.localizedDescription)
        }

        let entry = TrackFlightEntry(date: now, configuration: configuration, state: state)
        let refresh = Calendar.current.date(byAdding: .minute, value: 45, to: now) ?? now.addingTimeInterval(2700)
        return Timeline(entries: [entry], policy: .after(refresh))
    }

    private var sampleFlight: Flight {
        Flight(
            id: "preview",
            flightNumber: "XQ790",
            airlineName: "SunExpress",
            airlineIATA: "XQ",
            originIATA: "ESB",
            destinationIATA: "STR",
            departureLocal: "06:10",
            arrivalLocal: "08:35",
            durationMinutes: 145,
            departureTerminal: "D",
            arrivalTerminal: nil,
            gate: nil,
            status: "Planlanan",
            dataSource: "Asemanjoo",
            scheduledDepartureISO: nil,
            scheduledArrivalISO: nil,
            estimatedDepartureISO: nil,
            estimatedArrivalISO: nil,
            departureDelayMinutes: nil,
            arrivalDelayMinutes: nil,
            arrivalGate: nil,
            baggageBelt: nil,
            aircraftType: nil,
            aircraftRegistration: nil,
            callsign: nil,
            statusDetail: nil,
            flightStage: nil,
            delayStatus: nil,
            codeshareNumbers: nil
        )
    }
}

struct TrackFlightWidget: Widget {
    let kind = "TrackFlightWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: TrackFlightIntent.self, provider: TrackFlightProvider()) { entry in
            TrackFlightWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Uçuş durumu")
        .description("Seçtiğiniz uçuşu Asemanjoo üzerinden gösterir (anahtar gerekmez).")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct TrackFlightWidgetView: View {
    let entry: TrackFlightEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch entry.state {
        case .loading:
            VStack(alignment: .leading, spacing: 8) {
                Label("Yükleniyor…", systemImage: "airplane")
                    .font(.headline)
            }
        case let .flight(f):
            flightContent(f)
        case let .empty(msg):
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: "airplane.departure")
                    .font(.title2)
                Text("Veri yok")
                    .font(.headline)
                Text(msg)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        case let .error(msg):
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
                Text("Hata")
                    .font(.headline)
                Text(msg)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func flightContent(_ f: Flight) -> some View {
        VStack(alignment: .leading, spacing: family == .systemSmall ? 6 : 8) {
            HStack {
                Text(f.flightNumber)
                    .font(.headline.monospacedDigit())
                Spacer()
                if let st = f.status {
                    Text(st)
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.quaternary, in: Capsule())
                }
            }
            Text(f.airlineName)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            HStack(spacing: 12) {
                timeBlock(code: f.originIATA, time: f.departureLocal)
                Image(systemName: "arrow.right")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                timeBlock(code: f.destinationIATA, time: f.arrivalLocal)
            }

            if family == .systemMedium {
                HStack(spacing: 10) {
                    if let term = f.departureTerminal {
                        Label("T\(term)", systemImage: "building.2")
                            .font(.caption2)
                    }
                    if let gate = f.gate {
                        Label(gate, systemImage: "door.left.hand.open")
                            .font(.caption2)
                    }
                    if let mins = f.durationMinutes, mins > 0 {
                        Text("\(mins / 60)sa \(mins % 60)dk")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
            } else if let mins = f.durationMinutes, mins > 0 {
                Text("\(mins / 60)sa \(mins % 60)dk")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Text("Asemanjoo · yerel saat")
                .font(.system(size: 9))
                .foregroundStyle(.tertiary)
        }
    }

    private func timeBlock(code: String, time: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(time)
                .font(.title3.bold().monospacedDigit())
            Text(code)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}