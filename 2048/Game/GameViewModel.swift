import Foundation
import Observation

/// Connects the pure game logic with the UI and persistence.
@Observable
final class GameViewModel {
    private(set) var game: GameModel
    private(set) var bestScore: Int
    /// Tiles absorbed by the latest merges. The view keeps drawing them briefly
    /// so they can slide into their target before disappearing.
    private(set) var ghostTiles: [ConsumedTile] = []
    /// Increments with every move that changed the board.
    private(set) var moveCount = 0
    /// Per tile ID, the move number of its latest merge. Changes only when that tile merges,
    /// so the view can use it as a trigger for the merge "pulse".
    private(set) var mergeTokens: [Int: Int] = [:]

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

    /// Performs a move and returns what happened, or `nil` if the board did not change.
    @discardableResult
    func move(_ direction: Direction) -> MoveOutcome? {
        guard !game.isGameOver, !game.showsWinMessage else { return nil }
        guard let outcome = game.move(direction, using: &generator) else { return nil }
        moveCount += 1
        ghostTiles = outcome.consumedTiles
        let liveIDs = Set(game.board.tiles.map(\.tile.id))
        mergeTokens = mergeTokens.filter { liveIDs.contains($0.key) }
        for id in outcome.mergedTileIDs {
            mergeTokens[id] = moveCount
        }
        if game.score > bestScore {
            bestScore = game.score
            store.bestScore = bestScore
        }
        store.save(game)
        return outcome
    }

    /// Removes the absorbed tiles once their slide animation has finished.
    func clearGhostTiles() {
        ghostTiles = []
    }

    func newGame() {
        game = GameModel(using: &generator)
        ghostTiles = []
        mergeTokens = [:]
        store.save(game)
    }

    func continuePlaying() {
        game.continuePlaying()
        store.save(game)
    }
}
