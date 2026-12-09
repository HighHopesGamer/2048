import GameKit
import Observation
import UIKit

/// Talks to Game Center: signs the player in, publishes their record and loads the world ranking.
/// Apple hosts the leaderboard, so the app needs no server of its own.
@Observable
final class GameCenter {
    /// The leaderboard set up in App Store Connect. Never change it once the app is live.
    static let leaderboardID = "com.bartoszholecko.gra2048.best"
    /// How many players the ranking view lists above the divider.
    static let topCount = 10

    enum SignIn: Equatable {
        /// Waiting for Game Center to answer at launch.
        case checking
        /// Game Center offered a sign-in screen; the player can open it from the ranking.
        case available
        /// Signed out with no way in from the app (e.g. turned off in Settings or restricted).
        case unavailable
        case signedIn
    }

    enum Ranking: Equatable {
        case idle
        case loading
        case loaded(RankingSnapshot)
        case failed
    }

    private(set) var signIn: SignIn = .checking
    private(set) var ranking: Ranking = .idle
    /// The best score in the world, kept after the first successful load.
    private(set) var worldRecord: Int?
    private(set) var isPublishing = false
    /// Whether the last attempt to publish failed, so the ranking can say so.
    private(set) var publishFailed = false

    /// The player's Game Center nickname, shown next to "publish".
    var playerName: String? {
        signIn == .signedIn ? (demoPlayerName ?? GKLocalPlayer.local.displayName) : nil
    }

    /// The highest score this player is known to have published, from this device or loaded earlier.
    /// Shown in the ranking until Game Center catches up.
    @ObservationIgnored var knownPlayerScore = 0

    /// Called with the player's score already in the ranking, so the app does not offer to publish it again.
    @ObservationIgnored var onPlayerScoreLoaded: ((Int) -> Void)?

    @ObservationIgnored private var signInController: UIViewController?
    @ObservationIgnored private var demoPlayerName: String?
    @ObservationIgnored private var started = false

    // MARK: - Sign-in

    /// Starts Game Center sign-in. Safe to call more than once.
    func start() {
        guard !started else { return }
        started = true
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-demoRanking") {
            startDemo()
            return
        }
        #endif
        GKLocalPlayer.local.authenticateHandler = { [weak self] controller, _ in
            Task { @MainActor in self?.handleAuthentication(controller) }
        }
        // Game Center sometimes never answers (e.g. offline). Stop waiting after a while;
        // a late answer still updates the state.
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(10))
            if self?.signIn == .checking { self?.signIn = .unavailable }
        }
    }

    private func handleAuthentication(_ controller: UIViewController?) {
        if GKLocalPlayer.local.isAuthenticated {
            signInController = nil
            signIn = .signedIn
            Task { await loadRanking() }
        } else if let controller {
            // Show the sign-in screen only when the player asks for the ranking,
            // never on top of the game at launch.
            signInController = controller
            signIn = .available
        } else {
            signInController = nil
            signIn = .unavailable
            ranking = .idle
        }
    }

    /// Presents Game Center's own sign-in screen, if it offered one.
    func presentSignIn() {
        guard let controller = signInController, let presenter = UIApplication.shared.topViewController else { return }
        presenter.present(controller, animated: true)
    }

    // MARK: - Ranking

    func loadRanking() async {
        guard signIn == .signedIn, demoPlayerName == nil else { return }
        if case .loaded = ranking {} else { ranking = .loading }
        do {
            guard let board = try await GKLeaderboard.loadLeaderboards(IDs: [Self.leaderboardID]).first else {
                ranking = .failed
                return
            }
            let (local, entries, _) = try await board.loadEntries(
                for: .global,
                timeScope: .allTime,
                range: NSRange(location: 1, length: Self.topCount)
            )
            let snapshot = withKnownPlayerScore(RankingSnapshot(top: entries.map(Self.entry), player: local.map(Self.entry)))
            ranking = .loaded(snapshot)
            worldRecord = snapshot.worldRecord
            if let score = snapshot.player?.score {
                onPlayerScoreLoaded?(score)
            }
        } catch {
            if case .loaded = ranking {} else { ranking = .failed }
        }
    }

    /// Sends `score` to the world ranking. Returns whether it was accepted.
    func publish(_ score: Int) async -> Bool {
        guard signIn == .signedIn, !isPublishing else { return false }
        isPublishing = true
        publishFailed = false
        defer { isPublishing = false }
        if demoPlayerName != nil {
            showPublished(score)
            return true
        }
        do {
            try await GKLeaderboard.submitScore(
                score,
                context: 0,
                player: GKLocalPlayer.local,
                leaderboardIDs: [Self.leaderboardID]
            )
            showPublished(score)
            await loadRanking()
            return true
        } catch {
            publishFailed = true
            return false
        }
    }

    /// Shows a just-published score right away, without waiting for Game Center to list it.
    private func showPublished(_ score: Int) {
        knownPlayerScore = max(knownPlayerScore, score)
        if case .loaded(let snapshot) = ranking {
            ranking = .loaded(withKnownPlayerScore(snapshot))
            worldRecord = max(worldRecord ?? 0, score)
        }
    }

    private func withKnownPlayerScore(_ snapshot: RankingSnapshot) -> RankingSnapshot {
        let id = demoPlayerName == nil ? GKLocalPlayer.local.gamePlayerID : (snapshot.player?.id ?? "me")
        let name = demoPlayerName ?? GKLocalPlayer.local.displayName
        return snapshot.including(playerScore: knownPlayerScore, id: id, name: name, limit: Self.topCount)
    }

    private static func entry(_ entry: GKLeaderboard.Entry) -> RankingEntry {
        RankingEntry(id: entry.player.gamePlayerID, rank: entry.rank, name: entry.player.displayName, score: entry.score)
    }

    // MARK: - Demo

    #if DEBUG
    /// `-demoRanking` fills the ranking with sample players, for screenshots in the simulator.
    private func startDemo() {
        let names = ["Kasia_K", "neo2048", "Tomek", "mira.s", "LucasB", "anon_fox", "Ola", "Pixel", "jj_m", "Rafa"]
        let scores = [3_932_156, 3_871_004, 2_984_520, 2_310_772, 1_645_300, 1_202_488, 984_220, 811_036, 774_512, 703_240]
        let top = zip(names, scores).enumerated().map { index, pair in
            RankingEntry(id: "demo\(index)", rank: index + 1, name: pair.0, score: pair.1)
        }
        demoPlayerName = "bartek86"
        signIn = .signedIn
        let snapshot = RankingSnapshot(top: top, player: RankingEntry(id: "me", rank: 4812, name: "bartek86", score: 20_516))
        ranking = .loaded(snapshot)
        worldRecord = snapshot.worldRecord
    }
    #endif
}

extension UIApplication {
    /// The view controller currently on top, to present system screens from.
    var topViewController: UIViewController? {
        let scenes = connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? scenes.first?.windows.first
        var top = window?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}
