import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var rapidKey: String = ""
    @State private var saved = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("RapidAPI anahtarı", text: $rapidKey)
                        .textContentType(.password)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } header: {
                    Text("AeroDataBox (RapidAPI)")
                } footer: {
                    Text(
                        "Anahtar yokken uçuşlar Asemanjoo’dan gelir. Uzun vadeli tarife için rapidapi.com’da ücretsiz AeroDataBox aboneliği yapın; anahtarı buraya yapıştırın (yalnızca Keychain)."
                    )
                }

                Section {
                    if let tracked = TrackedFlightStore.load() {
                        LabeledContent("Rota", value: "\(tracked.originIATA)→\(tracked.destinationIATA)")
                        LabeledContent("Uçuş", value: tracked.flightNumber)
                    } else {
                        Text("Henüz izlenen uçuş yok. Bir uçuş detayından kaydedin.")
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Widget")
                } footer: {
                    Text("Widget, Asemanjoo’dan kendi başına veri çeker. Uzun bas → Widget’ı Düzenle ile kalkış, varış, uçuş no ve tarihi girin.")
                }

                Section {
                    Link("AeroDataBox – RapidAPI", destination: URL(string: "https://rapidapi.com/aedbx-aedbx/api/aerodatabox")!)
                    Link("Hava: Open-Meteo.com (CC BY 4.0)", destination: URL(string: "https://open-meteo.com/en/license")!)
                } header: {
                    Text("Veri atıfları")
                } footer: {
                    Text("Open-Meteo hava tahminleri Attribution 4.0 (CC BY 4.0) ile sunulur; uygun atıf verilir.")
                }
            }
            .navigationTitle("Ayarlar")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        let trimmed = rapidKey.trimmingCharacters(in: .whitespacesAndNewlines)
                        if trimmed.isEmpty {
                            KeychainHelper.deleteRapidAPIKey()
                        } else {
                            KeychainHelper.saveRapidAPIKey(trimmed)
                        }
                        saved = true
                        dismiss()
                    }
                }
            }
            .onAppear {
                rapidKey = KeychainHelper.loadRapidAPIKey() ?? ""
            }
        }
    }
}