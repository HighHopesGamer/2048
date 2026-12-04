import Foundation
import Testing
@testable import _048

@Suite("Moving and merging tiles")
struct BoardMoveTests {
    /// Moves a single row left (other rows empty).
    private func left(_ row: [Int]) -> (values: [Int], score: Int, moved: Bool) {
        let empty = [0, 0, 0, 0]
        let board = Board(values: [row, empty, empty, empty])
        let result = board.moved(.left)
        return (result.board.values[0], result.scoreGained, result.moved)
    }

    @Test("2 2 2 2 left → 4 4 _ _")
    func fourEqual() {
        let r = left([2, 2, 2, 2])
        #expect(r.values == [4, 4, 0, 0])
        #expect(r.score == 8)
    }

    @Test("2 2 4 _ left → 4 4 _ _ (each tile merges at most once)")
    func noDoubleMerge() {
        let r = left([2, 2, 4, 0])
        #expect(r.values == [4, 4, 0, 0])
        #expect(r.score == 4)
    }

    @Test("2 2 2 _ left → 4 2 _ _ (merging starts at the move side)")
    func mergeFromMoveSide() {
        let r = left([2, 2, 2, 0])
        #expect(r.values == [4, 2, 0, 0])
    }

    @Test("_ 2 2 2 right → _ _ 2 4")
    func mergeFromMoveSideRight() {
        let empty = [0, 0, 0, 0]
        let board = Board(values: [[0, 2, 2, 2], empty, empty, empty])
        #expect(board.moved(.right).board.values[0] == [0, 0, 2, 4])
    }

    @Test("Slide without merging")
    func slideOnly() {
        let r = left([0, 2, 0, 4])
        #expect(r.values == [2, 4, 0, 0])
        #expect(r.score == 0)
        #expect(r.moved)
    }

    @Test("Merging across gaps: 2 _ _ 2 → 4 _ _ _")
    func mergeAcrossGaps() {
        #expect(left([2, 0, 0, 2]).values == [4, 0, 0, 0])
    }

    @Test("4 4 8 8 left → 8 16 _ _")
    func twoPairs() {
        let r = left([4, 4, 8, 8])
        #expect(r.values == [8, 16, 0, 0])
        #expect(r.score == 24)
    }

    @Test("A move that changes nothing is not a move")
    func noChange() {
        let r = left([2, 4, 8, 16])
        #expect(!r.moved)
        #expect(r.values == [2, 4, 8, 16])
    }

    @Test("Up and down moves work on columns")
    func verticalMoves() {
        let board = Board(values: [
            [2, 0, 0, 0],
            [2, 0, 0, 0],
            [4, 0, 0, 0],
            [0, 0, 0, 0],
        ])
        #expect(board.moved(.up).board.values.map { $0[0] } == [4, 4, 0, 0])
        #expect(board.moved(.down).board.values.map { $0[0] } == [0, 0, 4, 4])
    }

    @Test("A merged tile keeps the id of the tile closer to the edge")
    func stableIDs() {
        let board = Board(values: [[2, 2, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]])
        let leading = board[Position(row: 0, column: 0)]!
        let trailing = board[Position(row: 0, column: 1)]!
        let result = board.moved(.left)
        #expect(result.board[Position(row: 0, column: 0)]?.id == leading.id)
        #expect(result.mergedTileIDs == [leading.id])
        #expect(result.consumedTiles == [ConsumedTile(tile: trailing, target: Position(row: 0, column: 0))])
    }

    @Test("A slid tile keeps its id")
    func slidIDs() {
        let board = Board(values: [[0, 0, 0, 8], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]])
        let tile = board[Position(row: 0, column: 3)]!
        #expect(board.moved(.left).board[Position(row: 0, column: 0)]?.id == tile.id)
    }
}

@Suite("Game state")
struct GameModelTests {
    @Test("A new game has two tiles worth 2 or 4")
    func newGame() {
        var rng = SeededGenerator(seed: 1)
        let game = GameModel(using: &rng)
        #expect(game.board.tiles.count == 2)
        #expect(game.board.tiles.allSatisfy { [2, 4].contains($0.tile.value) })
        #expect(game.score == 0)
    }

    @Test("A no-op move adds no tile and no points")
    func noTileAfterEmptyMove() {
        var rng = SeededGenerator(seed: 2)
        var game = GameModel(board: Board(values: [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
        ]))
        let before = game
        #expect(game.move(.left, using: &rng) == nil)
        #expect(game == before)
    }

    @Test("A changing move adds exactly one tile and scores points")
    func spawnAfterMove() {
        var rng = SeededGenerator(seed: 3)
        var game = GameModel(board: Board(values: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
        ]))
        let outcome = game.move(.left, using: &rng)
        #expect(outcome != nil)
        #expect(game.score == 4)
        #expect(game.board.tiles.count == 2)
        #expect(outcome?.spawned != nil)
    }

    @Test("New tiles: about 90% twos and 10% fours")
    func spawnDistribution() {
        var rng = SeededGenerator(seed: 42)
        var fours = 0
        let trials = 10_000
        for _ in 0..<trials {
            var board = Board()
            if board.spawnRandomTile(using: &rng)?.tile.value == 4 { fours += 1 }
        }
        let ratio = Double(fours) / Double(trials)
        #expect(ratio > 0.08 && ratio < 0.12)
    }

    @Test("Reaching 2048 wins, and Keep playing continues the game")
    func win() {
        var rng = SeededGenerator(seed: 4)
        var game = GameModel(board: Board(values: [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
        ]))
        #expect(!game.hasWon)
        let outcome = game.move(.left, using: &rng)
        #expect(outcome?.justWon == true)
        #expect(outcome?.highestMerge == 2048)
        #expect(game.showsWinMessage)

        game.continuePlaying()
        #expect(!game.showsWinMessage)
        let next = game.move(.right, using: &rng)
        #expect(next?.justWon != true)
    }

    @Test("Game over: full board with no possible merges")
    func gameOver() {
        let full = GameModel(board: Board(values: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2],
        ]))
        #expect(full.isGameOver)
        for direction in Direction.allCases {
            #expect(!full.board.moved(direction).moved)
        }

        let fullButMergeable = GameModel(board: Board(values: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 4],
        ]))
        #expect(!fullButMergeable.isGameOver)
    }

    @Test("A move that ends the game is reported")
    func moveIntoGameOver() {
        // Moving left merges 2 2 into 4, and the new tile fills the only empty cell.
        var rng = SeededGenerator(seed: 5)
        var game = GameModel(board: Board(values: [
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128],
            [64, 128, 2, 2],
        ]))
        let outcome = game.move(.left, using: &rng)
        // Row 4: 64 128 4 _ → the new tile (2 or 4) lands in the last cell.
        #expect(game.board.emptyPositions.isEmpty)
        let last = game.board.values[3]
        let expectedOver = last[3] != 4 // if a 4 spawned, 4 4 can still merge
        #expect(outcome?.isGameOver == expectedOver)
        #expect(game.isGameOver == expectedOver)
    }

    @Test("Game state round-trips through Codable")
    func codable() throws {
        var rng = SeededGenerator(seed: 6)
        var game = GameModel(using: &rng)
        game.move(.left, using: &rng)
        game.move(.up, using: &rng)
        let data = try JSONEncoder().encode(game)
        let decoded = try JSONDecoder().decode(GameModel.self, from: data)
        #expect(decoded == game)
    }

    @Test("The seeded generator is deterministic")
    func deterministic() {
        var a = SeededGenerator(seed: 7)
        var b = SeededGenerator(seed: 7)
        #expect(GameModel(using: &a) == GameModel(using: &b))
    }
}
