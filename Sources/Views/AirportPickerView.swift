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
            .onAppear { AirportCatalog.loadIfNeeded() }
        }
    }

    private var filtered: [Airport] {
        AirportCatalog.search(query)
    }
}