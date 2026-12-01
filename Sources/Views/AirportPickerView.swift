import SwiftUI

struct AirportPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedIATA: String
  @State private var query = ""

    var body: some View {
        NavigationStack {
            List(filtered) { airport in
                Button {
                    selectedIATA = airport.iata
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(airport.displayTitle)
                                .foregroundStyle(.primary)
                            Text(airport.displaySubtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if airport.iata == selectedIATA {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.tint)
                        }
                    }
                }
            }
            .searchable(text: $query, prompt: "IATA, şehir veya isim")
            .navigationTitle("Havalimanı seç")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    if let issue = AirportCatalog.loadIssue {
                        Text(issue)
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                    Text("\(AirportCatalog.airportCount) havalimanı · arama ile tümü")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(.bar)
            }
            .onAppear { AirportCatalog.loadIfNeeded() }
        }
    }

    private var filtered: [Airport] {
        AirportCatalog.search(query)
    }
}