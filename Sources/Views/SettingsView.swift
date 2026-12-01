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
                    let tracks = TrackedFlightStore.loadAll()
                    if tracks.isEmpty {
                        Text("Henüz takip yok. Arama veya detaydan yıldızla ekleyin.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(tracks) { t in
                            LabeledContent("\(t.originIATA)→\(t.destinationIATA)", value: t.flightNumber)
                        }
                    }
                } header: {
                    Text("Takip & widget")
                } footer: {
                    Text("Orta/büyük widget, mümkünse App Group’taki JSON listesinden 2–3 uçuş gösterir; ücretsiz imzada App Group çalışmazsa widget AppIntent yapılandırmasına düşer.")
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