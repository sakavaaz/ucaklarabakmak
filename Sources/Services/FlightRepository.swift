import Foundation

@MainActor
final class FlightRepository: ObservableObject {
    @Published var selectedDate: Date = FlightRepository.defaultTripDate
    @Published private(set) var state: FlightLoadState = .idle

    private let dateOnlyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar.current
        f.locale = Locale(identifier: "tr_TR")
        f.timeZone = TimeZone(identifier: "Europe/Istanbul")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private let displayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar.current
        f.locale = Locale(identifier: "tr_TR")
        f.timeZone = TimeZone(identifier: "Europe/Istanbul")
        f.dateStyle = .long
        f.timeStyle = .none
        return f
    }()

    static var defaultTripDate: Date {
        let cal = Calendar.current
        return cal.startOfDay(for: cal.date(byAdding: .day, value: 1, to: Date()) ?? Date())
    }

    var selectedDateISO: String {
        dateOnlyFormatter.string(from: selectedDate)
    }

    var selectedDateDisplay: String {
        displayFormatter.string(from: selectedDate)
    }

    func refresh() async {
        state = .loading
        let day = startOfDay(selectedDate)
        let iso = dateOnlyFormatter.string(from: day)

        if let key = KeychainHelper.loadRapidAPIKey(), !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            do {
                let client = AeroDataBoxClient(apiKey: key)
                let flights = try await client.fetchBetweenESBAndSTR(on: iso)
                if flights.isEmpty {
                    state = .empty(reason: "AeroDataBox bu tarih ve rota için uçuş döndürmedi.")
                } else {
                    state = .loaded(flights)
                }
            } catch {
                state = .failed(message: error.localizedDescription)
            }
            return
        }

        do {
            let client = AsemanjooClient()
            let flights = try await client.fetchESBSTR(on: day)
            if flights.isEmpty {
                state = .empty(
                    reason:
                    "Asemanjoo bu tarih için ESB↔STR uçuşu göstermiyor (program genelde 48 saate kadar). Yakın bir tarih seçin veya AeroDataBox anahtarı girin."
                )
            } else {
                state = .loaded(flights)
            }
        } catch {
            state = .failed(message: error.localizedDescription)
        }
    }

    private func startOfDay(_ date: Date) -> Date {
        Calendar.current.startOfDay(for: date)
    }
}