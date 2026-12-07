import WidgetKit
import SwiftUI

struct WidgetTrackedRow: Equatable {
    let flight: Flight
    let weather: FlightWeatherSnapshot?
}

struct TrackFlightEntry: TimelineEntry {
    let date: Date
    let configuration: TrackFlightIntent
    let state: WidgetFlightState
    let weather: FlightWeatherSnapshot?
    /// App Group mirror’dan (en fazla 3); boşsa yalnızca AppIntent.
    let trackedRows: [WidgetTrackedRow]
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
            state: .flight(sampleFlight),
            weather: nil,
            trackedRows: []
        )
    }

    func snapshot(for configuration: TrackFlightIntent, in context: Context) async -> TrackFlightEntry {
        let mirrored = TrackedFlightStore.readMirroredForWidget()
        let rows = await loadTrackedRows(Array(mirrored.prefix(3)))
        if let first = rows.first {
            let state: WidgetFlightState = first.flight.status == "Veri yok"
                ? .empty("Veri yok")
                : .flight(first.flight)
            return TrackFlightEntry(
                date: .now,
                configuration: configuration,
                state: state,
                weather: first.weather,
                trackedRows: rows
            )
        }
        return TrackFlightEntry(
            date: .now,
            configuration: configuration,
            state: .flight(sampleFlight),
            weather: nil,
            trackedRows: [WidgetTrackedRow(flight: sampleFlight, weather: nil)]
        )
    }

    func timeline(for configuration: TrackFlightIntent, in context: Context) async -> Timeline<TrackFlightEntry> {
        let now = Date()
        var state: WidgetFlightState = .loading
        var weather: FlightWeatherSnapshot?
        var trackedRows: [WidgetTrackedRow] = []

        let mirrored = TrackedFlightStore.readMirroredForWidget().prefix(3)
        if !mirrored.isEmpty {
            trackedRows = await loadTrackedRows(Array(mirrored))
            if let first = trackedRows.first {
                state = .flight(first.flight)
                weather = first.weather
            } else {
                state = .empty("Veri yok")
            }
            let entry = TrackFlightEntry(
                date: now,
                configuration: configuration,
                state: state,
                weather: weather,
                trackedRows: trackedRows
            )
            let refresh = Calendar.current.date(byAdding: .minute, value: 45, to: now) ?? now.addingTimeInterval(2700)
            return Timeline(entries: [entry], policy: .after(refresh))
        }

        let origin = configuration.origin.uppercased()
        let dest = configuration.destination.uppercased()
        let day = configuration.travelDay()

        do {
            var flights = try await AsemanjooClient().fetch(origin: origin, destination: dest, on: day)
            if let fn = configuration.normalizedFlightNumber() {
                flights = flights.filter { $0.flightNumber.uppercased().contains(fn) }
            }
            if let first = flights.first {
                state = .flight(first)
                if let oAP = AirportCatalog.airport(for: first.originIATA),
                   let dAP = AirportCatalog.airport(for: first.destinationIATA) {
                    let meteo = OpenMeteoClient.shared
                    async let oW = meteo.snapshot(airport: oAP, scheduledISO: first.scheduledDepartureISO)
                    async let dW = meteo.snapshot(airport: dAP, scheduledISO: first.scheduledArrivalISO)
                    weather = FlightWeatherSnapshot(origin: await oW, destination: await dW)
                }
            } else if configuration.normalizedFlightNumber() != nil {
                state = .empty("\(configuration.normalizedFlightNumber()!) bu tarihte bulunamadı.")
            } else {
                state = .empty("Bu rota ve tarihte ücretsiz kaynakta uçuş yok.")
            }
        } catch {
            state = .error(error.localizedDescription)
        }

        let entry = TrackFlightEntry(
            date: now,
            configuration: configuration,
            state: state,
            weather: weather,
            trackedRows: trackedRows
        )
        let refresh = Calendar.current.date(byAdding: .minute, value: 45, to: now) ?? now.addingTimeInterval(2700)
        return Timeline(entries: [entry], policy: .after(refresh))
    }

    private func loadTrackedRows(_ tracks: [TrackedFlight]) async -> [WidgetTrackedRow] {
        let meteo = OpenMeteoClient.shared
        var rows: [WidgetTrackedRow] = []
        for track in tracks {
            do {
                var flights = try await AsemanjooClient().fetch(
                    origin: track.originIATA,
                    destination: track.destinationIATA,
                    on: track.outboundDate
                )
                flights = flights.filter { $0.flightNumber.uppercased() == track.flightNumber.uppercased() }
                guard let flight = flights.first else {
                    rows.append(WidgetTrackedRow(flight: noDataFlight(for: track), weather: nil))
                    continue
                }
                var snap: FlightWeatherSnapshot?
                if let oAP = AirportCatalog.airport(for: flight.originIATA),
                   let dAP = AirportCatalog.airport(for: flight.destinationIATA) {
                    async let oW = meteo.snapshot(airport: oAP, scheduledISO: flight.scheduledDepartureISO)
                    async let dW = meteo.snapshot(airport: dAP, scheduledISO: flight.scheduledArrivalISO)
                    snap = FlightWeatherSnapshot(origin: await oW, destination: await dW)
                }
                rows.append(WidgetTrackedRow(flight: flight, weather: snap))
            } catch {
                continue
            }
        }
        return rows
    }

    private func noDataFlight(for track: TrackedFlight) -> Flight {
        Flight(
            id: track.id,
            flightNumber: track.flightNumber,
            airlineName: "—",
            airlineIATA: nil,
            originIATA: track.originIATA,
            destinationIATA: track.destinationIATA,
            departureLocal: "—",
            arrivalLocal: "—",
            durationMinutes: nil,
            departureTerminal: nil,
            arrivalTerminal: nil,
            gate: nil,
            status: "Veri yok",
            dataSource: "Ücretsiz FIDS",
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
            codeshareNumbers: nil,
            arrivalIsEstimate: false,
            departureIsEstimate: false
        )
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
            dataSource: "Ücretsiz FIDS",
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
            codeshareNumbers: nil,
            arrivalIsEstimate: false,
            departureIsEstimate: false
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
        .description("Takip ettiğiniz uçuşların özetini gösterir.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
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
                LastUpdatedLabel(date: entry.date)
            }
        case let .flight(f):
            if (family == .systemMedium || family == .systemLarge), entry.trackedRows.count > 1 {
                multiTrackedContent()
            } else {
                flightContent(f)
            }
        case let .empty(msg):
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: "airplane.departure")
                    .font(.title2)
                Text("Veri yok")
                    .font(.headline)
                Text(msg)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                LastUpdatedLabel(date: entry.date)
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
                LastUpdatedLabel(date: entry.date)
            }
        }
    }

    @ViewBuilder
    private func multiTrackedContent() -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Takip ettiklerim")
                .font(.caption.weight(.semibold))
            ForEach(entry.trackedRows.prefix(family == .systemLarge ? 3 : 2), id: \.flight.id) { row in
                HStack {
                    Text(row.flight.flightNumber).font(.caption.monospacedDigit()).bold()
                    Text("\(row.flight.originIATA)→\(row.flight.destinationIATA)")
                        .font(.caption2)
                    Spacer()
                    if row.flight.status == "Veri yok" {
                        Text("Veri yok").font(.caption2).foregroundStyle(.secondary)
                    } else {
                        Text("\(row.flight.scheduledDepartureAtOrigin())-\(row.flight.scheduledArrivalAtDestination())")
                            .font(.caption2.monospacedDigit())
                    }
                }
                if let w = row.weather?.origin {
                    WeatherCompactView(iata: row.flight.originIATA, weather: w)
                }
            }
            LastUpdatedLabel(date: entry.date)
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
                timeBlock(code: f.originIATA, time: f.scheduledDepartureAtOrigin())
                Image(systemName: "arrow.right")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                VStack(alignment: .leading, spacing: 0) {
                    timeBlock(code: f.destinationIATA, time: f.scheduledArrivalAtDestination())
                    if let foot = f.arrivalScheduleFootnote() {
                        Text(foot)
                            .font(.system(size: 8))
                            .foregroundStyle(.orange)
                    }
                }
            }

            if let p = FlightPresentation.progressFraction(flight: f) {
                FlightProgressBar(fraction: p)
            }

            if family == .systemMedium || family == .systemLarge {
                HStack(spacing: 10) {
                    if let term = f.departureTerminal {
                        Label("T\(term)", systemImage: "building.2")
                            .font(.caption2)
                    }
                    if let gate = f.gate {
                        Label(gate, systemImage: "door.left.hand.open")
                            .font(.caption2)
                    }
                    if let belt = f.baggageBelt {
                        Label(belt, systemImage: "suitcase")
                            .font(.caption2)
                    }
                    if let text = FlightPresentation.delayDisplayText(minutes: f.departureDelayMinutes ?? f.effectiveArrivalDelayMinutes()) {
                        Text(text)
                            .font(.caption2)
                            .foregroundStyle((f.departureDelayMinutes ?? f.effectiveArrivalDelayMinutes() ?? 0) > 0 ? .orange : .secondary)
                    }
                    if let type = f.aircraftType {
                        Text(type)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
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

            if let w = entry.weather, family != .systemSmall {
                HStack(spacing: 12) {
                    if let o = w.origin {
                        WeatherCompactView(iata: f.originIATA, weather: o)
                    }
                    if let d = w.destination {
                        WeatherCompactView(iata: f.destinationIATA, weather: d)
                    }
                }
            }

            HStack {
                Spacer()
                LastUpdatedLabel(date: entry.date)
            }
        }
    }

    private func timeBlock(code: String, time: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(time)
                .font(.title3.bold().monospacedDigit())
            Text(FlightPresentation.airportLocalCaption(iata: code))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}