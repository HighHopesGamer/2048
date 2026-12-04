import Foundation
import Testing
@testable import _048

@Suite("Persistence")
struct GameStoreTests {
    private func makeStore() -> GameStore {
        let name = "tests.\(UUID().uuidString)"
        return GameStore(defaults: UserDefaults(suiteName: name)!)
    }

    @Test("Saved game is restored")
    func restoresGame() {
        let store = makeStore()
        var rng = SeededGenerator(seed: 9)
        var game = GameModel(using: &rng)
        game.move(.left, using: &rng)
        store.save(game)
        #expect(store.loadGame() == game)
    }

    @Test("Best score is stored")
    func bestScore() {
        let store = makeStore()
        #expect(store.bestScore == 0)
        store.bestScore = 1234
        #expect(store.bestScore == 1234)
    }

    @Test("View model updates the best score as the score grows")
    func viewModelBestScore() {
        let store = makeStore()
        store.save(GameModel(board: Board(values: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
        ])))
        let model = GameViewModel(store: store)
        model.move(.left)
        #expect(model.score == 4)
        #expect(model.bestScore == 4)
        #expect(store.bestScore == 4)
        #expect(store.loadGame() == model.game)
    }

    @Test("A merge exposes the absorbed tile and a merge token for animation")
    func animationData() {
        let store = makeStore()
        store.save(GameModel(board: Board(values: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
        ])))
        let model = GameViewModel(store: store)
        let leading = model.game.board[Position(row: 0, column: 0)]!
        model.move(.left)
        #expect(model.moveCount == 1)
        #expect(model.ghostTiles.count == 1)
        #expect(model.ghostTiles.first?.target == Position(row: 0, column: 0))
        #expect(model.mergeTokens[leading.id] == 1)
        model.clearGhostTiles()
        #expect(model.ghostTiles.isEmpty)
    }
}
