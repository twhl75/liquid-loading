import SwiftUI

/// Test backgrounds. Glass reads very differently over a bright scene, a dark
/// one and a flat colour, so the demo can switch between all three.
enum WallpaperKind: String, CaseIterable, Identifiable {
    case night, day, plain

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .night: "Night"
        case .day: "Day"
        case .plain: "Flat"
        }
    }
}

struct Wallpaper: View {
    var kind: WallpaperKind

    var body: some View {
        switch kind {
        case .night:
            // Night sky, a lit horizon, then green water behind the bar.
            LinearGradient(stops: [
                .init(color: Color(red: 0.01, green: 0.01, blue: 0.03), location: 0),
                .init(color: Color(red: 0.07, green: 0.08, blue: 0.14), location: 0.45),
                .init(color: Color(red: 0.03, green: 0.05, blue: 0.08), location: 0.7),
                .init(color: Color(red: 0.06, green: 0.24, blue: 0.17), location: 1),
            ], startPoint: .top, endPoint: .bottom)
        case .day:
            // Blue sky, a pale horizon, then clear shallow water behind the bar.
            LinearGradient(stops: [
                .init(color: Color(red: 0.20, green: 0.52, blue: 0.76), location: 0),
                .init(color: Color(red: 0.62, green: 0.80, blue: 0.90), location: 0.45),
                .init(color: Color(red: 0.10, green: 0.45, blue: 0.60), location: 0.5),
                .init(color: Color(red: 0.42, green: 0.74, blue: 0.68), location: 0.8),
                .init(color: Color(red: 0.62, green: 0.76, blue: 0.60), location: 1),
            ], startPoint: .top, endPoint: .bottom)
        case .plain:
            Color(uiColor: .systemBackground)
        }
    }
}
