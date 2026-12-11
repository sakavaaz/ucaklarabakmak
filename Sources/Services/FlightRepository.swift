import Foundation

@MainActor
final class FlightRepository: ObservableObject {
    @Published var criteria: FlightSearchCriteria = SearchPreferencesStore.load()
    @Published var resultsTab: ResultsTab = .outbound
    @Published private(set) var state: FlightLoadState = .idle
    @Published private(set) var lastDataUpdate: Date?
    @Published private(set) var weatherByFlightID: [String: FlightWeatherSnapshot] = [:]

    enum ResultsTab: String, CaseIterable, Identifiable {
        case outbound
        case inbound

        var id: String { rawValue }

        var title: String {
            switch self {
            case .outbound: return "Gidiş"
            case .inbound: return "Dönüş"
            }
        }
    }

    private let dateOnlyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar.current
        f.locale = Locale(identifier: "tr_TR")
        f.timeZone = TimeZone.current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    var dateRange: ClosedRange<Date> {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let horizonDays = Self.hasPaidFlightAPIKey ? 60 : 2
        let end = cal.date(byAdding: .day, value: horizonDays, to: today) ?? today
        return today...end
    }

    private static var hasPaidFlightAPIKey: Bool {
        !(KeychainHelper.loadRapidAPIKey()?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
    }

    func persistCriteria() {
        SearchPreferencesStore.save(criteria)
    }

    func swapAirports() {
        let o = criteria.originIATA
        criteria.originIATA = criteria.destinationIATA
        criteria.destinationIATA = o
        persistCriteria()
    }

    func loadDemoScreenshot() async {
        criteria.originIATA = "ESB"
        criteria.destinationIATA = "STR"
        let trip = DemoScreenshotMode.sampleFlights
        state = .loaded(trip)
        lastDataUpdate = Date()
        weatherByFlightID = [
            trip.outbound[0].id: FlightWeatherSnapshot(
                origin: SampleFlightsCatalog.demoWeatherESB,
                destination: SampleFlightsCatalog.demoWeatherSTR
            ),
            trip.outbound[1].id: FlightWeatherSnapshot(
                origin: SampleFlightsCatalog.demoWeatherESB,
                destination: SampleFlightsCatalog.demoWeatherSTR
            ),
        ]
    }

    func refresh(pullToRefresh: Bool = false) async {
        if !pullToRefresh {
            state = .loading
        }
        persistCriteria()

        let origin = criteria.originIATA.uppercased()
        let dest = criteria.destinationIATA.uppercased()

        if origin == dest {
            lastDataUpdate = Date()
            state = .empty(reason: "Kalkış ve varış aynı olamaz.")
            return
        }

        guard AirportCatalog.airport(for: origin) != nil,
              AirportCatalog.airport(for: dest) != nil else {
            lastDataUpdate = Date()
            state = .empty(reason: "Seçilen havalimanı listede yok. Başka bir kod deneyin.")
            return
        }

        do {
            let outboundDay = startOfDay(criteria.outboundDate)
            let outbound = try await loadLeg(origin: origin, destination: dest, day: outboundDay)

            var inbound: [Flight] = []
            if criteria.tripMode == .roundTrip {
                let returnDay = startOfDay(criteria.returnDate)
                inbound = try await loadLeg(origin: dest, destination: origin, day: returnDay)
            }

            let trip = TripFlights(outbound: outbound, inbound: inbound)
            lastDataUpdate = Date()
            if trip.outbound.isEmpty && trip.inbound.isEmpty {
                weatherByFlightID = [:]
                state = .empty(reason: noDataMessage(origin: origin, destination: dest))
            } else {
                state = .loaded(trip)
                if trip.outbound.isEmpty && criteria.tripMode == .roundTrip {
                    resultsTab = .inbound
                } else {
                    resultsTab = .outbound
                }
                let visible = trip.outbound + trip.inbound
                await prefetchWeather(for: visible)
            }
        } catch {
            if error is CancellationError || Task.isCancelled { return }
            if let urlError = error as? URLError, urlError.code == .cancelled { return }
            if Self.isBenignCancellation(error) { return }
            lastDataUpdate = Date()
            state = .failed(message: Self.friendlyErrorMessage(error))
        }
    }

    private static func isBenignCancellation(_ error: Error) -> Bool {
        let ns = error as NSError
        if ns.domain == NSURLErrorDomain && ns.code == NSURLErrorCancelled { return true }
        if ns.localizedDescription.lowercased().contains("cancel") { return true }
        return false
    }

    private func prefetchWeather(for flights: [Flight]) async {
        var map: [String: FlightWeatherSnapshot] = [:]
        let client = OpenMeteoClient.shared
        await withTaskGroup(of: (String, FlightWeatherSnapshot?).self) { group in
            for flight in flights.prefix(30) {
                group.addTask {
                    guard let oAP = AirportCatalog.airport(for: flight.originIATA),
                          let dAP = AirportCatalog.airport(for: flight.destinationIATA) else {
                        return (flight.id, nil)
                    }
                    async let oW = client.snapshot(airport: oAP, scheduledISO: flight.scheduledDepartureISO)
                    async let dW = client.snapshot(airport: dAP, scheduledISO: flight.scheduledArrivalISO)
                    let snap = FlightWeatherSnapshot(origin: await oW, destination: await dW)
                    return (flight.id, snap)
                }
            }
            for await pair in group {
                if let snap = pair.1 {
                    map[pair.0] = snap
                }
            }
        }
        weatherByFlightID = map
    }

    private func loadLeg(origin: String, destination: String, day: Date) async throws -> [Flight] {
        try await FlightLegLoader.fetch(origin: origin, destination: destination, on: day)
    }

    private func noDataMessage(origin: String, destination: String) -> String {
        if Self.hasPaidFlightAPIKey {
            return "\(origin)→\(destination) rotası için seçilen tarihlerde uçuş bulunamadı."
        }
        return "\(origin)→\(destination) için seçilen tarihte uçuş bulunamadı. Liste genelde bugün ve yarını kapsar; tarihi değiştirmeyi deneyin."
    }

    private static func friendlyErrorMessage(_ error: Error) -> String {
        if error is CancellationError || (error as? URLError)?.code == .cancelled {
            return "Yenileme iptal edildi."
        }
        if let err = error as? AsemanjooError {
            return err.localizedDescription
        }
        return "Uçuş listesi alınamadı. İnterneti kontrol edip tekrar deneyin."
    }

    private func startOfDay(_ date: Date) -> Date {
        Calendar.current.startOfDay(for: date)
    }
}