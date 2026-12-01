import SwiftUI
import WidgetKit

struct FlightDetailView: View {
    let flight: Flight
    let travelDate: Date
    @State private var trackedSaved = false

  private var originTZ: TimeZone {
        AirportCatalog.airport(for: flight.originIATA)?.timeZone ?? .current
    }

    private var destTZ: TimeZone {
        AirportCatalog.airport(for: flight.destinationIATA)?.timeZone ?? .current
    }

    var body: some View {
        List {
            headerSection
            timelineSection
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
            sourceSection
            widgetSection
        }
        .navigationTitle("Uçuş detayı")
        .navigationBarTitleDisplayMode(.inline)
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
                delayMinutes: flight.departureDelayMinutes
            )
            if let progress = FlightPresentation.progressFraction(stage: flight.flightStage) {
                ProgressView(value: progress)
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
                delayMinutes: flight.arrivalDelayMinutes
            )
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
            Button {
                TrackedFlightStore.save(
                    TrackedFlight(
                        originIATA: flight.originIATA,
                        destinationIATA: flight.destinationIATA,
                        flightNumber: flight.flightNumber,
                        outboundDate: travelDate
                    )
                )
                WidgetCenter.shared.reloadTimelines(ofKind: "TrackFlightWidget")
                trackedSaved = true
            } label: {
                Label("İzlenen uçuş olarak kaydet", systemImage: "pin.fill")
            }
            if trackedSaved {
                Text("Widget verisini kendisi çeker. Ana ekrandaki widget’ı düzenleyip aynı rotayı ve uçuş numarasını girin (App Group yok).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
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
}

private struct TimelineLeg: View {
    let title: String
    let timeZone: TimeZone
    let scheduledISO: String?
    let estimatedISO: String?
    let delayMinutes: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            if let sched = FlightPresentation.hm(iso: scheduledISO, timeZone: timeZone) {
                LabeledContent("Planlanan", value: sched)
                    .font(.body.monospacedDigit())
            }
            if let est = FlightPresentation.hm(iso: estimatedISO, timeZone: timeZone) {
                LabeledContent("Güncel", value: est)
                    .font(.body.monospacedDigit())
                    .foregroundStyle(.primary)
            }
            if let delayMinutes {
                let sign = delayMinutes > 0 ? "+" : ""
                Text("Gecikme: \(sign)\(delayMinutes) dk")
                    .font(.caption)
                    .foregroundStyle(delayMinutes > 0 ? .orange : .secondary)
            }
        }
        .padding(.vertical, 2)
    }
}