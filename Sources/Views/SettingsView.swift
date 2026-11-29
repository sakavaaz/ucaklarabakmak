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
                    Link("AeroDataBox – RapidAPI", destination: URL(string: "https://rapidapi.com/aedbx-aedbx/api/aerodatabox")!)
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