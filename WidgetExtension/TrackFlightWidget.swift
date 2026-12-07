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
        TrackFlightEntry(date: .now, configuration: configuration, state: .loading, weather: nil, trackedRows: [])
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
                state = .empty("Takip listesi boş.")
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
            let client = AsemanjooClient()
            var flights = try await client.fetch(origin: origin, destination: dest, on: day)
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
        let client = AsemanjooClient()
        let meteo = OpenMeteoClient.shared
        var rows: [WidgetTrackedRow] = []
        for track in tracks {
            do {
                var flights = try await client.fetch(
                    origin: track.originIATA,
                    destination: track.destinationIATA,
                    on: track.outboundDate
                )
                flights = flights.filter { $0.flightNumber.uppercased() == track.flightNumber.uppercased() }
                guard let flight = flights.first else { continue }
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
            codeshareNumbers: nil,
            arrivalIsEstimate: false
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
                    Text("\(row.flight.departureTimeAtOrigin())-\(row.flight.arrivalTimeAtDestination())")
                        .font(.caption2.monospacedDigit())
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
                    if let d = f.departureDelayMinutes ?? f.arrivalDelayMinutes, d != 0 {
                        Text("+\(d)dk")
                            .font(.caption2)
                            .foregroundStyle(.orange)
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

            if family == .systemLarge {
                if let w = entry.weather {
                    VStack(alignment: .leading, spacing: 4) {
                        if let o = w.origin {
                            weatherLine(label: "Kalkış", iata: f.originIATA, w: o)
                        }
                        if let d = w.destination {
                            weatherLine(label: "Varış", iata: f.destinationIATA, w: d)
                        }
                    }
                    .font(.caption)
                }
                if let stage = f.flightStage {
                    Text("Aşama: \(stage)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            HStack {
                Text("Asemanjoo · yerel saat")
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
                Spacer()
                LastUpdatedLabel(date: entry.date)
            }
        }
    }

    private func weatherLine(label: String, iata: String, w: AirportWeather) -> some View {
        HStack(spacing: 6) {
            Image(systemName: WeatherPresentation.symbolName(for: w.weatherCode))
            Text("\(label) \(iata): \(Int(w.temperatureC.rounded()))°C, rüzgâr \(Int(w.windKmh.rounded())) km/s")
            if w.precipitationMm > 0.05 {
                Text("yağış \(String(format: "%.1f", w.precipitationMm)) mm")
            }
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