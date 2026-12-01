import SwiftUI
import WidgetKit

struct FlightDetailView: View {
    let flight: Flight
    let travelDate: Date
    @State private var trackedSaved = false

    var body: some View {
        List {
            Section {
                HStack(spacing: 16) {
                    AirlineBadge(airlineName: flight.airlineName, code: flight.airlineIATA)
                    VStack(alignment: .leading) {
                        Text(flight.airlineName)
                            .font(.title3.weight(.semibold))
                        Text(flight.flightNumber)
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowBackground(Color.clear)
            }

            Section("Uçuş") {
                LabeledContent("Kalkış", value: "\(flight.originIATA) · \(flight.departureLocal)")
                LabeledContent("Varış", value: "\(flight.destinationIATA) · \(flight.arrivalLocal)")
                if let m = flight.durationMinutes {
                    LabeledContent("Süre", value: "\(m / 60) saat \(m % 60) dk")
                }
                if let st = flight.status {
                    LabeledContent("Durum", value: st)
                }
            }

            Section("Terminal / Kapı") {
                LabeledContent("Kalkış terminali", value: flight.departureTerminal ?? "—")
                LabeledContent("Varış terminali", value: flight.arrivalTerminal ?? "—")
                LabeledContent("Kapı", value: flight.gate ?? "—")
            }

            Section("Kaynak") {
                LabeledContent("Veri", value: flight.dataSource)
                Text("Saatler ilgili havalimanının yerel saatidir.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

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
        .navigationTitle("Uçuş detayı")
        .navigationBarTitleDisplayMode(.inline)
    }
}