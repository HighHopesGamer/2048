import Foundation

/// Co się wydarzyło w ruchu, który zmienił planszę.
nonisolated struct MoveOutcome: Sendable {
    var scoreGained: Int
    var mergedTileIDs: Set<Int>
    var consumedTiles: [ConsumedTile]
    var spawned: (tile: Tile, position: Position)?
    /// Najwyższa wartość powstała z połączenia w tym ruchu (0, gdy nic się nie połączyło).
    var highestMerge: Int
    /// Czy w tym ruchu po raz pierwszy osiągnięto 2048.
    var justWon: Bool
    /// Czy po tym ruchu nie ma już żadnego możliwego ruchu.
    var isGameOver: Bool
}

/// Stan rozgrywki – czysta logika, bez SwiftUI. Zapisywany przez `Codable`.
nonisolated struct GameModel: Codable, Hashable, Sendable {
    static let winningValue = 2048

    private(set) var board: Board
    private(set) var score: Int
    /// Czy na planszy pojawiło się już 2048.
    private(set) var hasWon: Bool
    /// Czy gracz po wygranej wybrał „Graj dalej”.
    private(set) var keepPlaying: Bool

    /// Nowa gra: pusta plansza z dwoma losowymi kafelkami.
    init<G: RandomNumberGenerator>(size: Int = Board.defaultSize, using generator: inout G) {
        var board = Board(size: size)
        board.spawnRandomTile(using: &generator)
        board.spawnRandomTile(using: &generator)
        self.init(board: board)
    }

    /// Gra z podaną planszą (np. w testach).
    init(board: Board, score: Int = 0, keepPlaying: Bool = false) {
        self.board = board
        self.score = score
        self.hasWon = board.maxValue >= GameModel.winningValue
        self.keepPlaying = keepPlaying
    }

    var isGameOver: Bool { !board.canMove }

    /// Czy pokazać komunikat o wygranej (wygrana i gracz jeszcze nie wybrał „Graj dalej”).
    var showsWinMessage: Bool { hasWon && !keepPlaying }

    mutating func continuePlaying() {
        keepPlaying = true
    }

    /// Wykonuje ruch. Gdy ruch niczego nie zmienia – zwraca `nil` i nie dodaje kafelka.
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

/// Prosty, deterministyczny generator (SplitMix64) – do testów i odtwarzalnych rozgrywek.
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
