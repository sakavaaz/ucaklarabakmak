import MapKit
import SwiftUI

struct FlightRouteMapView: View {
    let flight: Flight

    @State private var camera: MapCameraPosition = .automatic

    private var originAP: Airport? { AirportCatalog.airport(for: flight.originIATA) }
    private var destAP: Airport? { AirportCatalog.airport(for: flight.destinationIATA) }

    private var progressFraction: Double? {
        FlightPresentation.progressFraction(flight: flight)
    }

    private var mapProgress: Double {
        progressFraction ?? 0
    }

    private var showInFlightPosition: Bool {
        guard let p = progressFraction else { return false }
        return p > 0.02 && p < 0.98
    }

    var body: some View {
        Group {
            if let originAP, let destAP {
                Map(position: $camera) {
                    Annotation(flight.originIATA, coordinate: .init(latitude: originAP.lat, longitude: originAP.lon)) {
                        Image(systemName: "airplane.departure")
                            .padding(6)
                            .background(.thinMaterial, in: Circle())
                    }
                    Annotation(flight.destinationIATA, coordinate: .init(latitude: destAP.lat, longitude: destAP.lon)) {
                        Image(systemName: "airplane.arrival")
                            .padding(6)
                            .background(.thinMaterial, in: Circle())
                    }
                    let route = FlightPresentation.greatCircleCoordinates(from: originAP, to: destAP)
                    MapPolyline(coordinates: route)
                        .stroke(.blue, lineWidth: 2)
                    if showInFlightPosition {
                        let plane = FlightPresentation.greatCirclePoint(from: originAP, to: destAP, fraction: mapProgress)
                        Annotation("Tahmini konum", coordinate: plane) {
                            VStack(spacing: 2) {
                                Image(systemName: "airplane")
                                    .font(.caption.bold())
                                Text("Tahmini konum")
                                    .font(.system(size: 8))
                            }
                            .padding(4)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 6))
                        }
                    } else if progressFraction == nil {
                        Annotation("Kalkış noktası", coordinate: .init(latitude: originAP.lat, longitude: originAP.lon)) {
                            EmptyView()
                        }
                    }
                }
                .mapStyle(.standard(elevation: .flat))
                .frame(height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .onAppear {
                    fitCamera(origin: originAP, dest: destAP)
                }
            } else {
                ContentUnavailableView("Harita", systemImage: "map", description: Text("Havalimanı koordinatları yüklenemedi."))
                    .frame(height: 120)
            }
        }
    }

    private func fitCamera(origin: Airport, dest: Airport) {
        let midLat = (origin.lat + dest.lat) / 2
        let midLon = (origin.lon + dest.lon) / 2
        let span = MKCoordinateSpan(
            latitudeDelta: max(abs(origin.lat - dest.lat) * 1.6, 4),
            longitudeDelta: max(abs(origin.lon - dest.lon) * 1.6, 4)
        )
        camera = .region(MKCoordinateRegion(center: .init(latitude: midLat, longitude: midLon), span: span))
    }
}