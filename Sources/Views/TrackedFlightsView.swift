import SwiftUI

struct TrackedFlightsView: View {
    @StateObject private var model = TrackedFlightsViewModel()
    @State private var selectedFlight: Flight?
    @State private var selectedTravelDate: Date?

    var body: some View {
        NavigationStack {
            Group {
                if model.isLoading && model.records.isEmpty {
                    ProgressView("Takip edilen uçuşlar yükleniyor…")
                } else if model.records.isEmpty {
                    ContentUnavailableView(
                        "Takip yok",
                        systemImage: "star",
                        description: Text("Arama sonuçlarından veya uçuş detayından yıldızla ekleyin.")
                    )
                } else {
                    List {
                        ForEach(model.records) { record in
                            Button {
                                selectedFlight = record.flight
                                selectedTravelDate = record.track.outboundDate
                            } label: {
                                TrackedFlightRowView(record: record)
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete { idx in
                            for i in idx {
                                model.remove(track: model.records[i].track)
                            }
                        }

                        Section {
                            LastUpdatedLabel(date: model.lastUpdated)
                            if DemoScreenshotMode.isActive {
                                Text("Örnek veri (CI demo modu)")
                                    .font(.caption2)
                                    .foregroundStyle(.orange)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Takip ettiklerim")
            .refreshable { await model.reload() }
            .task { await model.reload() }
            .navigationDestination(item: $selectedFlight) { flight in
                FlightDetailView(
                    flight: flight,
                    travelDate: selectedTravelDate ?? Date(),
                    lastDataUpdate: model.lastUpdated
                )
            }
        }
    }
}

struct TrackedFlightRowView: View {
    let record: TrackedFlightRecord

    private func trackedDateLabel(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateStyle = .medium
        f.timeStyle = .none
        return f.string(from: date)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(record.flight.flightNumber)
                    .font(.headline.monospacedDigit())
                Spacer()
                if let st = record.flight.status {
                    StatusChip(text: st)
                }
            }
            Text("\(record.track.originIATA) → \(record.track.destinationIATA) · \(record.flight.airlineName)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(trackedDateLabel(record.track.outboundDate))
                .font(.caption2)
                .foregroundStyle(.secondary)
            if record.flight.status == "Veri yok" {
                Text("Veri yok")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                HStack(spacing: 12) {
                    AirportTimeColumn(
                        iata: record.flight.originIATA,
                        time: record.flight.scheduledDepartureAtOrigin(),
                        footnote: record.flight.departureScheduleFootnote()
                    )
                    Image(systemName: "arrow.right").font(.caption)
                    AirportTimeColumn(
                        iata: record.flight.destinationIATA,
                        time: record.flight.scheduledArrivalAtDestination(),
                        footnote: record.flight.arrivalScheduleFootnote(),
                        dayBadge: record.flight.arrivalDayOffsetBadge()
                    )
                }
            }
            if record.flight.status != "Veri yok",
               let p = FlightPresentation.progressFraction(flight: record.flight) {
                FlightProgressBar(fraction: p)
            }
            HStack {
                if let text = FlightPresentation.delayDisplayText(minutes: record.flight.departureDelayMinutes) {
                    Text("Gecikme \(text)")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
                if let w = record.weather {
                    HStack(spacing: 8) {
                        if let o = w.origin {
                            WeatherCompactView(iata: record.flight.originIATA, weather: o)
                        }
                        if let dest = w.destination {
                            WeatherCompactView(iata: record.flight.destinationIATA, weather: dest)
                        }
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}
