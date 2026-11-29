import SwiftUI

struct ContentView: View {
    @StateObject private var repository = FlightRepository()
    @State private var showSettings = false

  private var dateRange: ClosedRange<Date> {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let end = cal.date(byAdding: .day, value: 14, to: today) ?? today
        return today...end
    }

    var body: some View {
        NavigationStack {
            Group {
                switch repository.state {
                case .idle, .loading:
                    if case .loading = repository.state {
                        ProgressView("Uçuşlar yükleniyor…")
                    } else {
                        ContentUnavailableView(
                            "Hoş geldiniz",
                            systemImage: "airplane",
                            description: Text("Yenilemek için aşağı çekin.")
                        )
                    }
                case let .loaded(flights):
                    List(flights) { flight in
                        FlightRowView(flight: flight)
                    }
                case let .empty(reason):
                    emptyView(title: "Veri yok", reason: reason)
                case let .failed(message):
                    emptyView(title: "Veri yok", reason: message)
                }
            }
            .navigationTitle("Uçaklara Bak")
            .toolbar {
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
                await repository.refresh()
            }
            .task(id: repository.selectedDateISO) {
                await repository.refresh()
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
        .safeAreaInset(edge: .top) {
            headerBanner
        }
    }

    private var headerBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(RouteConfig.routeTitle)
                .font(.subheadline.weight(.semibold))
            DatePicker(
                "Tarih",
                selection: $repository.selectedDate,
                in: dateRange,
                displayedComponents: .date
            )
            .environment(\.locale, Locale(identifier: "tr_TR"))
            .datePickerStyle(.compact)
            .accessibilityLabel("Uçuş tarihi")
            if Calendar.current.isDate(repository.selectedDate, inSameDayAs: FlightRepository.defaultTripDate) {
                Text("Varsayılan: yarın — \(repository.selectedDateDisplay)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text(repository.selectedDateDisplay)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.bar)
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