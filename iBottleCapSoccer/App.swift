import SwiftUI

@main
struct BottleCapSoccerApp: App {
    @State private var app = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(app)
                .preferredColorScheme(app.settings.appearance.colorScheme)
                .tint(Palette.accent)
        }
    }
}
