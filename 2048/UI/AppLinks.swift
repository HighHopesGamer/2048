import Foundation

/// Public web pages of the app, hosted with GitHub Pages from the `docs/` folder.
enum AppLinks {
    static let website = URL(string: "https://highhopesgamer.github.io/2048/")!

    /// The privacy policy, scrolled to the section in the app's current language.
    static var privacyPolicy: URL {
        let language = Bundle.main.preferredLocalizations.first == "pl" ? "pl" : "en"
        return URL(string: "privacy.html#\(language)", relativeTo: website)!.absoluteURL
    }
}
