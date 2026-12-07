import SwiftUI
import WidgetKit

struct FlightDetailView: View {
    @State private var flight: Flight
    let travelDate: Date
    let lastDataUpdate: Date?
    @State private var isTracked: Bool
    @State private var weather: FlightWeatherSnapshot?
    @State private var screenUpdatedAt: Date?
    @State private var liveActivityActive = false
    private let demoWeatherSeed: FlightWeatherSnapshot?

    init(
        flight: Flight,
        travelDate: Date,
        lastDataUpdate: Date?,
        demoWeather: FlightWeatherSnapshot? = nil
    ) {
        _flight = State(initialValue: flight)
        self.travelDate = travelDate
        self.lastDataUpdate = lastDataUpdate
        self.demoWeatherSeed = demoWeather
        _isTracked = State(initialValue: TrackedFlightStore.isTracked(flight, travelDate: travelDate))
        _liveActivityActive = State(initialValue: FlightLiveActivityManager.isActive(flightID: flight.id))
    }

    private var originTZ: TimeZone {
        AirportCatalog.airport(for: flight.originIATA)?.timeZone ?? .current
    }

    private var destTZ: TimeZone {
        AirportCatalog.airport(for: flight.destinationIATA)?.timeZone ?? .current
    }

    var body: some View {
        List {
            headerSection
            if AirportCatalog.airport(for: flight.originIATA) != nil,
               AirportCatalog.airport(for: flight.destinationIATA) != nil {
                Section {
                    FlightRouteMapView(flight: flight)
                        .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                } header: {
                    Text("Rota haritası")
                } footer: {
                    Text("Uçak konumu, kalkış–varış saatlerine göre tahmini interpolasyondur.")
                        .font(.caption2)
                }
            }
            timelineSection
            weatherSection
            if hasOperationsSection {
                operationsSection
            }
            if hasAircraftSection {
                aircraftSection
            }
            if let shares = flight.codeshareNumbers, !shares.isEmpty {
                Section("Kod paylaşımı") {
                    ForEach(shares, id: \.self) { Text($0).font(.body.monospacedDigit()) }
                }
            }
            liveActivitySection
            sourceSection
            widgetSection
            Section {
                LastUpdatedLabel(date: screenUpdatedAt ?? lastDataUpdate)
            }
        }
        .navigationTitle("Uçuş detayı")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    isTracked = TrackedFlightStore.toggle(flight, travelDate: travelDate)
                    WidgetCenter.shared.reloadTimelines(ofKind: "TrackFlightWidget")
                } label: {
                    Image(systemName: isTracked ? "star.fill" : "star")
                        .foregroundStyle(isTracked ? .yellow : .secondary)
                }
                .accessibilityLabel(isTracked ? "Takipten çıkar" : "Takip et")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await reloadDetail() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .accessibilityLabel("Yenile")
            }
        }
        .task(id: flight.id) {
            if let demoWeatherSeed {
                weather = demoWeatherSeed
                screenUpdatedAt = Date()
            } else {
                await loadWeather()
            }
        }
        .refreshable { await reloadDetail() }
    }

    private var headerSection: some View {
        Section {
            HStack(spacing: 16) {
                AirlineBadge(airlineName: flight.airlineName, code: flight.airlineIATA)
                VStack(alignment: .leading, spacing: 6) {
                    Text(flight.airlineName)
                        .font(.title3.weight(.semibold))
                    Text(flight.flightNumber)
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(.secondary)
                    if let badge = statusBadgeText {
                        StatusChip(text: badge)
                    }
                }
            }
            .listRowBackground(Color.clear)
        }
    }

    private var timelineSection: some View {
        Section("Zaman çizelgesi") {
            TimelineLeg(
                title: "Kalkış · \(flight.originIATA)",
                timeZone: originTZ,
                scheduledISO: flight.scheduledDepartureISO,
                estimatedISO: flight.estimatedDepartureISO,
                delayMinutes: flight.effectiveDepartureDelayMinutes(),
                scheduledLabel: flight.departureIsEstimate ? "Tahmini kalkış" : "Planlanan",
                localCaption: FlightPresentation.airportLocalCaption(iata: flight.originIATA)
            )
            if let progress = FlightPresentation.progressFraction(flight: flight) {
                FlightProgressBar(fraction: progress)
                    .padding(.vertical, 4)
                if let stage = flight.flightStage {
                    Text(stageLabel(stage))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else if let m = flight.durationMinutes, m > 0 {
                HStack {
                    Image(systemName: "clock")
                        .foregroundStyle(.secondary)
                    Text("Planlanan süre: \(m / 60) sa \(m % 60) dk")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            TimelineLeg(
                title: "Varış · \(flight.destinationIATA)",
                timeZone: destTZ,
                scheduledISO: flight.scheduledArrivalISO,
                estimatedISO: flight.estimatedArrivalISO,
                delayMinutes: flight.effectiveArrivalDelayMinutes(),
                scheduledLabel: flight.arrivalIsEstimate ? "Tahmini varış" : "Planlanan",
                localCaption: FlightPresentation.airportLocalCaption(iata: flight.destinationIATA),
                dayBadge: flight.arrivalDayOffsetBadge()
            )
        }
    }

    @ViewBuilder
    private var weatherSection: some View {
        if weather?.origin != nil || weather?.destination != nil {
            Section("Hava (planlanan saatte)") {
                if let w = weather?.origin {
                    WeatherRowView(airportIATA: flight.originIATA, label: "Kalkış", weather: w)
                }
                if let w = weather?.destination {
                    WeatherRowView(airportIATA: flight.destinationIATA, label: "Varış", weather: w)
                }
                Link("Hava verisi: Open-Meteo.com (CC BY 4.0)", destination: URL(string: "https://open-meteo.com/")!)
                    .font(.caption2)
            }
        }
    }

    private var liveActivitySection: some View {
        Section("Canlı Etkinlik") {
            if FlightLiveActivityManager.isSupported {
                Button {
                    FlightLiveActivityManager.startOrUpdate(
                        flightID: flight.id,
                        flight: flight,
                        originWeather: weather?.origin,
                        destWeather: weather?.destination,
                        updatedAt: screenUpdatedAt ?? lastDataUpdate ?? .now
                    )
                    liveActivityActive = true
                } label: {
                    Label("Kilit ekranı / Dynamic Island", systemImage: "platter.filled.bottom.and.arrow.up.iphone")
                }
                if liveActivityActive {
                    Button("Canlı Etkinliği durdur", role: .destructive) {
                        FlightLiveActivityManager.end(flightID: flight.id)
                        liveActivityActive = false
                    }
                }
                Text("Yalnızca uygulama açıkken veya siz yenilediğinizde güncellenir (push/APNs yok).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("Canlı Etkinlik bu cihazda kapalı (Ayarlar → Uçaklara Bak).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var hasOperationsSection: Bool {
        [
            flight.departureTerminal,
            flight.arrivalTerminal,
            flight.gate,
            flight.arrivalGate,
            flight.baggageBelt,
            flight.statusDetail,
            flight.delayStatus,
        ].contains { $0 != nil }
    }

    private var operationsSection: some View {
        Section("Operasyon") {
            optionalRow("Kalkış terminali", flight.departureTerminal)
            optionalRow("Varış terminali", flight.arrivalTerminal)
            optionalRow("Kalkış kapısı", flight.gate)
            optionalRow("Varış kapısı", flight.arrivalGate)
            optionalRow("Bagaj bandı", flight.baggageBelt)
            optionalRow("Durum metni", flight.statusDetail)
            optionalRow("Gecikme göstergesi", flight.delayStatus.map { delayStatusLabel($0) })
        }
    }

    private var hasAircraftSection: Bool {
        flight.aircraftType != nil || flight.aircraftRegistration != nil || flight.callsign != nil
    }

    private var aircraftSection: some View {
        Section("Uçak") {
            optionalRow("Tip", flight.aircraftType)
            optionalRow("Kuyruk", flight.aircraftRegistration)
            optionalRow("Çağrı işareti", flight.callsign)
        }
    }

    private var sourceSection: some View {
        Section("Kaynak") {
            LabeledContent("Veri", value: flight.dataSource)
            Text("Saatler ilgili havalimanının yerel saatidir; tahmin/gerçek zaman API’den geldiyse gösterilir.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var widgetSection: some View {
        Section {
            Text("Takip ettiklerim listesine yıldızla eklenir. Orta/büyük widget, App Group mümkünse bu listeyi (en fazla 3) gösterir; aksi halde widget düzenleyicisindeki AppIntent ayarları kullanılır.")
                .font(.caption)
                .foregroundStyle(.secondary)
        } header: {
            Text("Widget")
        }
    }

    private var statusBadgeText: String? {
        flight.status
    }

    @ViewBuilder
    private func optionalRow(_ label: String, _ value: String?) -> some View {
        if let value {
            LabeledContent(label, value: value)
        }
    }

    private func stageLabel(_ stage: String) -> String {
        switch stage.uppercased() {
        case "SCHEDULED": return "Aşama: planlandı"
        case "ON_GROUND", "TAXIING": return "Aşama: yer operasyonu"
        case "DEPARTED", "EN_ROUTE", "AIRBORNE": return "Aşama: havada"
        case "LANDED": return "Aşama: indi"
        case "CANCELLED": return "Aşama: iptal"
        default: return "Aşama: \(stage)"
        }
    }

    private func delayStatusLabel(_ raw: String) -> String {
        switch raw.uppercased() {
        case "GREEN": return "Yeşil (zamanında)"
        case "YELLOW": return "Sarı (hafif gecikme)"
        case "RED": return "Kırmızı (gecikme)"
        default: return raw
        }
    }

    private func loadWeather() async {
        guard let oAP = AirportCatalog.airport(for: flight.originIATA),
              let dAP = AirportCatalog.airport(for: flight.destinationIATA) else { return }
        let client = OpenMeteoClient.shared
        async let o = client.snapshot(airport: oAP, scheduledISO: flight.scheduledDepartureISO)
        async let d = client.snapshot(airport: dAP, scheduledISO: flight.scheduledArrivalISO)
        weather = FlightWeatherSnapshot(origin: await o, destination: await d)
        screenUpdatedAt = Date()
    }

    private func reloadDetail() async {
        do {
            let rows = try await FlightLegLoader.fetch(
                origin: flight.originIATA,
                destination: flight.destinationIATA,
                on: travelDate
            )
            if let match = rows.first(where: { $0.flightNumber == flight.flightNumber }) {
                flight = match
            }
        } catch is CancellationError {
            return
        } catch let urlError as URLError where urlError.code == .cancelled {
            return
        } catch {
            // keep existing flight; weather may still refresh
        }
        await loadWeather()
        if liveActivityActive {
            FlightLiveActivityManager.startOrUpdate(
                flightID: flight.id,
                flight: flight,
                originWeather: weather?.origin,
                destWeather: weather?.destination,
                updatedAt: screenUpdatedAt ?? .now
            )
        }
    }
}

private struct TimelineLeg: View {
    let title: String
    let timeZone: TimeZone
    let scheduledISO: String?
    let estimatedISO: String?
    let delayMinutes: Int?
    var scheduledLabel: String = "Planlanan"
    var localCaption: String?
    var dayBadge: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            if let localCaption {
                Text(localCaption)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if let sched = FlightPresentation.hm(iso: scheduledISO, timeZone: timeZone) {
                HStack {
                    LabeledContent(scheduledLabel, value: sched)
                        .font(.body.monospacedDigit())
                    if let dayBadge {
                        Text(dayBadge)
                            .font(.caption2.bold())
                            .foregroundStyle(.orange)
                    }
                }
            }
            if let est = FlightPresentation.hm(iso: estimatedISO, timeZone: timeZone) {
                LabeledContent("Güncel", value: est)
                    .font(.body.monospacedDigit())
                    .foregroundStyle(.primary)
            }
            if let text = FlightPresentation.delayDisplayText(minutes: delayMinutes) {
                Text("Gecikme: \(text)")
                    .font(.caption)
                    .foregroundStyle((delayMinutes ?? 0) > 0 ? .orange : .secondary)
            }
        }
        .padding(.vertical, 2)
    }
}