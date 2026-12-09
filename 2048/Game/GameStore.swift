import Foundation

/// Persists the current game and the best score locally on the device.
nonisolated struct GameStore: @unchecked Sendable {
    private enum Key {
        static let bestScore = "bestScore"
        static let savedGame = "savedGame"
        static let publishedScore = "publishedScore"
    }

    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var bestScore: Int {
        get { defaults.integer(forKey: Key.bestScore) }
        nonmutating set { defaults.set(newValue, forKey: Key.bestScore) }
    }

    /// The highest score already published to the world ranking.
    var publishedScore: Int {
        get { defaults.integer(forKey: Key.publishedScore) }
        nonmutating set { defaults.set(newValue, forKey: Key.publishedScore) }
    }

    func loadGame() -> GameModel? {
        guard let data = defaults.data(forKey: Key.savedGame) else { return nil }
        return try? JSONDecoder().decode(GameModel.self, from: data)
    }

    func save(_ game: GameModel) {
        guard let data = try? JSONEncoder().encode(game) else { return }
        defaults.set(data, forKey: Key.savedGame)
    }
}
