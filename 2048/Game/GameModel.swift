import Foundation

/// What happened in a move that changed the board.
nonisolated struct MoveOutcome: Sendable {
    var scoreGained: Int
    var mergedTileIDs: Set<Int>
    var consumedTiles: [ConsumedTile]
    var spawned: (tile: Tile, position: Position)?
    /// Highest value created by a merge in this move (0 when nothing merged).
    var highestMerge: Int
    /// Whether 2048 was reached for the first time in this move.
    var justWon: Bool
    /// Whether no moves are left after this one.
    var isGameOver: Bool
}

/// Game state: pure logic, no SwiftUI. Persisted via `Codable`.
nonisolated struct GameModel: Codable, Hashable, Sendable {
    static let winningValue = 2048

    private(set) var board: Board
    private(set) var score: Int
    /// Whether 2048 has appeared on the board.
    private(set) var hasWon: Bool
    /// Whether the player chose "Keep playing" after winning.
    private(set) var keepPlaying: Bool

    /// New game: an empty board with two random tiles.
    init<G: RandomNumberGenerator>(size: Int = Board.defaultSize, using generator: inout G) {
        var board = Board(size: size)
        board.spawnRandomTile(using: &generator)
        board.spawnRandomTile(using: &generator)
        self.init(board: board)
    }

    /// A game with the given board (e.g. in tests).
    init(board: Board, score: Int = 0, keepPlaying: Bool = false) {
        self.board = board
        self.score = score
        self.hasWon = board.maxValue >= GameModel.winningValue
        self.keepPlaying = keepPlaying
    }

    var isGameOver: Bool { !board.canMove }

    /// Whether to show the win message (won and the player has not chosen "Keep playing" yet).
    var showsWinMessage: Bool { hasWon && !keepPlaying }

    mutating func continuePlaying() {
        keepPlaying = true
    }

    /// Performs a move. If nothing changes, returns `nil` and adds no tile.
    @discardableResult
    mutating func move<G: RandomNumberGenerator>(_ direction: Direction, using generator: inout G) -> MoveOutcome? {
        let result = board.moved(direction)
        guard result.moved else { return nil }

        board = result.board
        score += result.scoreGained
        let spawned = board.spawnRandomTile(using: &generator)

        let highestMerge = result.mergedTileIDs
            .compactMap { id in board.tiles.first { $0.tile.id == id }?.tile.value }
            .max() ?? 0
        let wasWon = hasWon
        hasWon = hasWon || board.maxValue >= GameModel.winningValue

        return MoveOutcome(
            scoreGained: result.scoreGained,
            mergedTileIDs: result.mergedTileIDs,
            consumedTiles: result.consumedTiles,
            spawned: spawned,
            highestMerge: highestMerge,
            justWon: hasWon && !wasWon,
            isGameOver: isGameOver
        )
    }
}

/// A simple deterministic generator (SplitMix64) for tests and reproducible games.
nonisolated struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
