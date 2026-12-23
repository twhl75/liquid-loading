import LiquidGlassProgress
import SwiftUI

/// The demo's one screen: a wallpaper and Safari's bottom bar, nothing else.
/// Reload in the address field runs a page load; More (⋯) opens the options
/// for the background, light/dark mode and accessibility settings.
struct GalleryView: View {
    @State private var simulator = LoadSimulator()
    @State private var showsOptions = false

    // Remembered between launches; also settable with launch arguments,
    // e.g. `-wallpaper plain -appearance light`.
    @AppStorage("wallpaper") private var wallpaper: WallpaperKind = .night
    @AppStorage("appearance") private var appearance: DemoAppearance = .dark
    @State private var reduceMotion = false
    @State private var reduceTransparency = false
    @State private var increaseContrast = false

    // The system's own settings, so the in-app switches add to them.
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.accessibilityReduceTransparency) private var systemReduceTransparency
    @Environment(\.colorSchemeContrast) private var systemContrast

    var body: some View {
        Color.clear
            .background { Wallpaper(kind: wallpaper).ignoresSafeArea() }
            .safeAreaInset(edge: .bottom) {
                SafariBottomBar(
                    state: simulator.state,
                    onReload: simulator.reload,
                    onMore: { showsOptions = true }
                )
                .padding(.top, 4)
            }
            .tint(.blue)
            // Preview the accessibility settings without leaving the app.
            .environment(\._accessibilityReduceMotion, reduceMotion || systemReduceMotion)
            .environment(\._accessibilityReduceTransparency, reduceTransparency || systemReduceTransparency)
            .environment(\._colorSchemeContrast, increaseContrast ? .increased : systemContrast)
            .sheet(isPresented: $showsOptions) {
                options
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
            .preferredColorScheme(appearance.colorScheme)
    }

    private var options: some View {
        NavigationStack {
            Form {
                Section("Appearance") {
                    LabeledPicker("Background", selection: $wallpaper, options: WallpaperKind.allCases) { $0.title }
                    LabeledPicker("Mode", selection: $appearance, options: DemoAppearance.allCases) { $0.title }
                }
                Section("Accessibility") {
                    Toggle("Reduce Motion", isOn: $reduceMotion)
                    Toggle("Reduce Transparency", isOn: $reduceTransparency)
                    Toggle("Increase Contrast", isOn: $increaseContrast)
                }
            }
            .navigationTitle("Options")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { showsOptions = false }
                }
            }
        }
    }
}

// MARK: - Settings

enum DemoAppearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

private struct LabeledPicker<Option: Hashable & Identifiable>: View {
    let title: LocalizedStringKey
    @Binding var selection: Option
    let options: [Option]
    let label: (Option) -> LocalizedStringKey

    init(_ title: LocalizedStringKey, selection: Binding<Option>, options: [Option], label: @escaping (Option) -> LocalizedStringKey) {
        self.title = title
        _selection = selection
        self.options = options
        self.label = label
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
            Picker(title, selection: $selection) {
                ForEach(options) { option in
                    Text(label(option)).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
    }
}

#Preview {
    GalleryView()
}
