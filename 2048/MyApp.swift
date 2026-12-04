import SwiftUI

@main struct MyApp: App {
    @AppStorage(AppearanceMode.storageKey) private var appearance: AppearanceMode = .automatic

    var body: some Scene {
        WindowGroup {
            GameView()
                .onChange(of: appearance, initial: true) { _, mode in
                    mode.apply()
                }
                // The window may not exist yet on the very first `onChange`; apply again once it does.
                .onAppear { appearance.apply() }
        }
    }
}
