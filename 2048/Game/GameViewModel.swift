import Foundation
import Observation

/// Connects the pure game logic with the UI and persistence.
@Observable
final class GameViewModel {
    private(set) var game: GameModel
    private(set) var bestScore: Int
    /// Outcome of the most recent move, used by the view for animations and haptics.
    private(set) var lastOutcome: MoveOutcome?

    @ObservationIgnored private let store: GameStore
    @ObservationIgnored private var generator = SystemRandomNumberGenerator()

    init(store: GameStore = GameStore()) {
        self.store = store
        var generator = SystemRandomNumberGenerator()
        let game = store.loadGame() ?? GameModel(using: &generator)
        self.game = game
        self.bestScore = max(store.bestScore, game.score)
        store.save(game)
    }

    var score: Int { game.score }
    var isGameOver: Bool { game.isGameOver }
    var showsWinMessage: Bool { game.showsWinMessage }

    /// Whether starting a new game would throw away progress worth confirming.
    var needsNewGameConfirmation: Bool { game.score > 0 && !game.isGameOver }

    func move(_ direction: Direction) {
        guard !game.isGameOver, !game.showsWinMessage else { return }
        guard let outcome = game.move(direction, using: &generator) else { return }
        lastOutcome = outcome
        if game.score > bestScore {
            bestScore = game.score
            store.bestScore = bestScore
        }
        store.save(game)
    }

    func newGame() {
        game = GameModel(using: &generator)
        lastOutcome = nil
        store.save(game)
    }

    func continuePlaying() {
        game.continuePlaying()
        store.save(game)
    }
}
