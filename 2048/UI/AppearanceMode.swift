import SwiftUI
import UIKit

/// The user's appearance choice. Stored by raw value, so never rename the cases.
enum AppearanceMode: String, CaseIterable, Identifiable {
    case automatic
    case light
    case dark

    static let storageKey = "appearanceMode"

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .automatic: "Automatic"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var symbolName: String {
        switch self {
        case .automatic: "circle.lefthalf.filled"
        case .light: "sun.max"
        case .dark: "moon"
        }
    }

    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .automatic: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }

    /// Applies the mode to every window of the app. `.unspecified` reliably
    /// returns control to the system setting.
    @MainActor
    func apply() {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.overrideUserInterfaceStyle = interfaceStyle
            }
        }
    }
}
