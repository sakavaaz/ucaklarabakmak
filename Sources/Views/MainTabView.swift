import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            ContentView()
                .tabItem {
                    Label("Ara", systemImage: "magnifyingglass")
                }
            TrackedFlightsView()
                .tabItem {
                    Label("Takip ettiklerim", systemImage: "star.fill")
                }
        }
    }
}

struct DemoScreenshotHost: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Group {
            switch DemoScreenshotMode.screen {
            case "detail":
                NavigationStack {
                    FlightDetailView(
                        flight: DemoScreenshotMode.sampleFlight,
                        travelDate: Date(),
                        lastDataUpdate: Date(),
                        demoWeather: FlightWeatherSnapshot(
                            origin: SampleFlightsCatalog.demoWeatherESB,
                            destination: SampleFlightsCatalog.demoWeatherSTR
                        )
                    )
                    .navigationTitle("Uçuş detayı")
                }
            case "tracked":
                TrackedFlightsView()
            case "dark", "search":
                MainTabView()
            default:
                MainTabView()
            }
        }
        .preferredColorScheme(DemoScreenshotMode.useDarkAppearance ? .dark : nil)
    }
}

struct RootView: View {
    var body: some View {
        if DemoScreenshotMode.isActive {
            DemoScreenshotHost()
        } else {
            MainTabView()
        }
    }
}