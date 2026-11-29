import SwiftUI

enum AirlinePalette {
    static func color(for code: String?) -> Color {
        guard let c = code?.uppercased(), let first = c.first else { return .accentColor }
        let palette: [Character: Color] = [
            "X": Color(red: 0.95, green: 0.35, blue: 0.15),
            "P": Color(red: 0.05, green: 0.45, blue: 0.85),
            "T": Color(red: 0.75, green: 0.05, blue: 0.15),
            "V": Color(red: 0.2, green: 0.65, blue: 0.45),
            "L": Color(red: 0.35, green: 0.2, blue: 0.65),
            "A": Color(red: 0.85, green: 0.55, blue: 0.1),
        ]
        return palette[first] ?? .accentColor
    }

    static func initials(airline: String, code: String?) -> String {
        if let code, !code.isEmpty { return String(code.prefix(2)) }
        let parts = airline.split(separator: " ").filter { !$0.isEmpty }
        if parts.count >= 2 {
            return "\(parts[0].prefix(1))\(parts[1].prefix(1))".uppercased()
        }
        return String(airline.prefix(2)).uppercased()
    }
}

struct AirlineBadge: View {
    let airlineName: String
    let code: String?

    var body: some View {
        ZStack {
            Circle()
                .fill(AirlinePalette.color(for: code).gradient)
            Text(AirlinePalette.initials(airline: airlineName, code: code))
                .font(.caption2.bold())
                .foregroundStyle(.white)
        }
        .frame(width: 40, height: 40)
        .accessibilityHidden(true)
    }
}

struct DurationLabel: View {
    let minutes: Int?

    var body: some View {
        if let minutes, minutes > 0 {
            Text("\(minutes / 60)sa \(minutes % 60)dk")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

struct StatusChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(.quaternary, in: Capsule())
    }
}