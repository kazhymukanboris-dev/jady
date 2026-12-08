import SwiftUI
import SwiftData

@main
struct JadyApp: App {
    init() {
        Appearance.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.light)
                .tint(Theme.accent)
                .environment(\.locale, Locale(identifier: "ru_RU"))
        }
        .modelContainer(for: [Deck.self, Card.self, StudyDay.self])
    }
}

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage(SettingsKeys.didSeedSampleData) private var didSeed = false

    var body: some View {
        HomeView()
            .onAppear {
                guard !didSeed else { return }
                SampleData.seed(into: modelContext)
                didSeed = true
            }
    }
}
