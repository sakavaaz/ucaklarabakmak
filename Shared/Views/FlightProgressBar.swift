import SwiftUI

struct FlightProgressBar: View {
    let fraction: Double

    var body: some View {
        GeometryReader { geo in
            let clamped = min(max(fraction, 0), 1)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.secondary.opacity(0.2))
                Capsule()
                    .fill(Color.accentColor)
                    .frame(width: geo.size.width * clamped)
                Image(systemName: "airplane")
                    .font(.caption2.bold())
                    .foregroundStyle(.primary)
                    .offset(x: max(0, geo.size.width * clamped - 10))
            }
        }
        .frame(height: 10)
        .accessibilityLabel("Uçuş ilerlemesi")
        .accessibilityValue("\(Int(min(max(fraction, 0), 1) * 100)) yüzde")
    }
}