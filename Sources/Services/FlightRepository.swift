import Foundation

@MainActor
final class FlightRepository: ObservableObject {
    @Published private(set) var state: FlightLoadState = .idle

    func refresh() async {
        state = .loading
        let date = FlightQuery.localDate

        if let key = KeychainHelper.loadRapidAPIKey(), !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            do {
                let client = AeroDataBoxClient(apiKey: key)
                let flights = try await client.fetchESBDeparturesToSTR(on: date)
                if flights.isEmpty {
                    state = .empty(reason: "AeroDataBox bu rota ve tarih için uçuş döndürmedi. Kapsam veya sefer olmayabilir.")
                } else {
                    state = .loaded(flights)
                }
            } catch {
                state = .failed(message: error.localizedDescription)
            }
            return
        }

        do {
            let navo = Navo24Client()
            let flights = try await navo.fetchESBtoSTR(on: date)
            if flights.isEmpty {
                state = .empty(
                    reason:
                    "Anahtarsız Navo24 kaynağı ESB→STR için veri sunmuyor (ESB henüz tam kapsamda değil; Navo24 en fazla ~7 gün ileriye bakar). Gelecek tarihler için Ayarlar’dan ücretsiz RapidAPI anahtarınızı girin (AeroDataBox)."
                )
            } else {
                state = .loaded(flights)
            }
        } catch let error as Navo24Error {
            switch error {
            case .rateLimited:
                state = .empty(
                    reason:
                    "Navo24 ücretsiz deneme limiti doldu. 12 Aralık 2026 için Ayarlar’dan RapidAPI (AeroDataBox) anahtarını girin."
                )
            default:
                state = .failed(message: error.localizedDescription)
            }
        } catch {
            state = .failed(message: "Ağ hatası: \(error.localizedDescription)")
        }
    }
}