import SwiftUI
import WidgetKit

struct ContentView: View {
    @StateObject private var repository = FlightRepository()
    @State private var showSettings = false
    @State private var pickerField: PickerField?
    @State private var selectedFlight: Flight?
    @State private var trackRefreshToken = UUID()

    enum PickerField: Identifiable {
        case origin, destination
        var id: Self { self }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchHeader
                resultsBody
            }
            .navigationTitle("Uçaklara Bak")
            .toolbar {
                if DemoScreenshotMode.isActive {
                    ToolbarItem(placement: .principal) {
                        Text("Örnek veri")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Ayarlar")
                }
            }
            .refreshable {
                if DemoScreenshotMode.isActive {
                    await repository.loadDemoScreenshot()
                } else {
                    await repository.refresh(pullToRefresh: true)
                }
            }
            .task(id: refreshToken) {
                if DemoScreenshotMode.isActive && DemoScreenshotMode.screen == "search" {
                    await repository.loadDemoScreenshot()
                } else {
                    await repository.refresh()
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(item: $pickerField) { field in
                switch field {
                case .origin:
                    AirportPickerView(selectedIATA: $repository.criteria.originIATA)
                case .destination:
                    AirportPickerView(selectedIATA: $repository.criteria.destinationIATA)
                }
            }
            .navigationDestination(item: $selectedFlight) { flight in
                FlightDetailView(
                    flight: flight,
                    travelDate: travelDate(for: flight),
                    lastDataUpdate: repository.lastDataUpdate
                )
            }
        }
        .onAppear {
            AirportCatalog.loadIfNeeded()
            var c = repository.criteria
            SearchPreferencesStore.clampDates(&c)
            repository.criteria = c
        }
    }

    private var refreshToken: String {
        let c = repository.criteria
        let ret = c.tripMode == .roundTrip ? dateOnly.string(from: c.returnDate) : ""
        return "\(c.originIATA)-\(c.destinationIATA)-\(c.tripMode.rawValue)-\(dateOnly.string(from: c.outboundDate))-\(ret)"
    }

    private let dateOnly: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private var searchHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                airportButton(iata: repository.criteria.originIATA, label: "Nereden") {
                    pickerField = .origin
                }
                Button {
                    repository.swapAirports()
                    Task { await repository.refresh() }
                } label: {
                    Image(systemName: "arrow.left.arrow.right.circle.fill")
                        .font(.title2)
                        .symbolRenderingMode(.hierarchical)
                }
                .accessibilityLabel("Kalkış ve varışı değiştir")
                airportButton(iata: repository.criteria.destinationIATA, label: "Nereye") {
                    pickerField = .destination
                }
            }

            Picker("Seyahat", selection: $repository.criteria.tripMode) {
                ForEach(TripMode.allCases, id: \.self) { mode in
                    Text(mode.label).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            DatePicker(
                "Gidiş tarihi",
                selection: $repository.criteria.outboundDate,
                in: repository.dateRange,
                displayedComponents: .date
            )
            .environment(\.locale, Locale(identifier: "tr_TR"))

            if repository.criteria.tripMode == .roundTrip {
                DatePicker(
                    "Dönüş tarihi",
                    selection: $repository.criteria.returnDate,
                    in: repository.criteria.outboundDate...repository.dateRange.upperBound,
                    displayedComponents: .date
                )
                .environment(\.locale, Locale(identifier: "tr_TR"))
            }

            if case let .loaded(trip) = repository.state, repository.criteria.tripMode == .roundTrip {
                Picker("Sekme", selection: $repository.resultsTab) {
                    Text("Gidiş (\(trip.outbound.count))").tag(FlightRepository.ResultsTab.outbound)
                    Text("Dönüş (\(trip.inbound.count))").tag(FlightRepository.ResultsTab.inbound)
                }
                .pickerStyle(.segmented)
            }
        }
        .padding()
        .background(.bar)
    }

    @ViewBuilder
    private var resultsBody: some View {
        switch repository.state {
        case .idle, .loading:
            Spacer()
            if case .loading = repository.state {
                ProgressView("Uçuşlar yükleniyor…")
            } else {
                ContentUnavailableView(
                    "Uçuş ara",
                    systemImage: "airplane.departure",
                    description: Text("Güzergâh ve tarihi seçin; liste otomatik yenilenir.")
                )
            }
            Spacer()
        case let .loaded(trip):
            let flights = currentFlights(from: trip)
            if flights.isEmpty {
                emptyView(
                    title: "Veri yok",
                    reason: repository.criteria.tripMode == .roundTrip
                        ? (repository.resultsTab == .outbound
                            ? "Gidiş tarihinde uçuş bulunamadı."
                            : "Dönüş tarihinde uçuş bulunamadı.")
                        : "Bu tarihte uçuş bulunamadı."
                )
            } else {
                List {
                    ForEach(flights) { flight in
                        HStack(alignment: .top, spacing: 8) {
                            Button {
                                selectedFlight = flight
                            } label: {
                                FlightCardView(
                                    flight: flight,
                                    weather: repository.weatherByFlightID[flight.id]
                                )
                            }
                            .buttonStyle(.plain)
                            Button {
                                let day = travelDate(for: flight)
                                _ = TrackedFlightStore.toggle(flight, travelDate: day)
                                trackRefreshToken = UUID()
                                WidgetCenter.shared.reloadTimelines(ofKind: "TrackFlightWidget")
                            } label: {
                                Image(systemName: TrackedFlightStore.isTracked(flight, travelDate: travelDate(for: flight)) ? "star.fill" : "star")
                                    .foregroundStyle(.yellow.opacity(TrackedFlightStore.isTracked(flight, travelDate: travelDate(for: flight)) ? 1 : 0.35))
                                    .padding(.top, 8)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(
                                TrackedFlightStore.isTracked(flight, travelDate: travelDate(for: flight))
                                    ? "Takipten çıkar" : "Takip et"
                            )
                        }
                        .id("\(flight.id)-\(trackRefreshToken.uuidString)")
                    }
                    Section {
                        LastUpdatedLabel(date: repository.lastDataUpdate)
                    }
                }
                .listStyle(.insetGrouped)
            }
        case let .empty(reason):
            VStack {
                emptyView(title: "Veri yok", reason: reason)
                LastUpdatedLabel(date: repository.lastDataUpdate)
                    .padding()
            }
        case let .failed(message):
            VStack {
                emptyView(title: "Hata", reason: message)
                LastUpdatedLabel(date: repository.lastDataUpdate)
                    .padding()
            }
        }
    }

    private func travelDate(for flight: Flight) -> Date {
        if repository.criteria.tripMode == .roundTrip,
           repository.resultsTab == .inbound {
            return Calendar.current.startOfDay(for: repository.criteria.returnDate)
        }
        return Calendar.current.startOfDay(for: repository.criteria.outboundDate)
    }

    private func currentFlights(from trip: TripFlights) -> [Flight] {
        if repository.criteria.tripMode == .oneWay {
            return trip.outbound
        }
        return repository.resultsTab == .outbound ? trip.outbound : trip.inbound
    }

    private func airportButton(iata: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let ap = AirportCatalog.airport(for: iata) {
                    Text(ap.displayTitle)
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.leading)
                } else {
                    Text(iata)
                        .font(.title2.bold().monospaced())
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func emptyView(title: String, reason: String) -> some View {
        ContentUnavailableView {
            Label(title, systemImage: "tray")
        } description: {
            Text(reason)
        } actions: {
            Button("Yenile") {
                Task { await repository.refresh() }
            }
        }
    }
}

#Preview {
    ContentView()
}