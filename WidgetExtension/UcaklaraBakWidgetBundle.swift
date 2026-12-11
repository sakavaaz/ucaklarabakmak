import WidgetKit
import SwiftUI

@main
struct UcaklaraBakWidgetBundle: WidgetBundle {
    var body: some Widget {
        TrackFlightWidget()
        FlightLiveActivityWidget()
    }
}