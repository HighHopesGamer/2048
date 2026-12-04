import Foundation

/// Swipe direction.
nonisolated enum Direction: CaseIterable, Sendable {
    case up, down, left, right
}

/// A cell position (row, column), counted from the top-left corner.
nonisolated struct Position: Hashable, Codable, Sendable {
    var row: Int
    var column: Int
}

/// A single tile. `id` stays stable across moves so the view can animate slides.
nonisolated struct Tile: Identifiable, Hashable, Codable, Sendable {
    let id: Int
    var value: Int
}

/// A tile absorbed by a merge. It disappears, but the view can slide it to its target first.
nonisolated struct ConsumedTile: Hashable, Sendable {
    let tile: Tile
    let target: Position
}

/// The result of a single move.
nonisolated struct MoveResult: Sendable {
    /// The board after the move (without the new random tile).
    var board: Board
    /// Points earned in this move (sum of the newly merged tile values).
    var scoreGained: Int
    /// Whether the move changed anything.
    var moved: Bool
    /// IDs of merged tiles (they keep the `id` of the tile closer to the edge).
    var mergedTileIDs: Set<Int>
    /// Tiles absorbed by merges.
    var consumedTiles: [ConsumedTile]
}

/// The 2048 board: pure logic with no UI dependencies.
nonisolated struct Board: Hashable, Codable, Sendable {
    static let defaultSize = 4

    let size: Int
    private(set) var cells: [[Tile?]]
    /// Next free tile ID.
    private(set) var nextID: Int

    init(size: Int = Board.defaultSize) {
        self.size = size
        self.cells = Array(repeating: Array(repeating: nil, count: size), count: size)
        self.nextID = 1
    }

    /// Creates a board from values (0 = empty cell). Handy in tests.
    init(values: [[Int]]) {
        precondition(!values.isEmpty && values.allSatisfy { $0.count == values.count }, "Board must be square")
        self.init(size: values.count)
        for r in 0..<size {
            for c in 0..<size where values[r][c] != 0 {
                place(value: values[r][c], at: Position(row: r, column: c))
            }
        }
    }

    // MARK: - Reading

    subscript(position: Position) -> Tile? {
        cells[position.row][position.column]
    }

    /// Board values (0 = empty cell).
    var values: [[Int]] {
        cells.map { row in row.map { $0?.value ?? 0 } }
    }

    var emptyPositions: [Position] {
        allPositions.filter { self[$0] == nil }
    }

    var allPositions: [Position] {
        (0..<size).flatMap { r in (0..<size).map { c in Position(row: r, column: c) } }
    }

    /// All tiles with their positions.
    var tiles: [(tile: Tile, position: Position)] {
        allPositions.compactMap { p in self[p].map { ($0, p) } }
    }

    var maxValue: Int {
        tiles.map(\.tile.value).max() ?? 0
    }

    /// Whether any move would change the board.
    var canMove: Bool {
        if !emptyPositions.isEmpty { return true }
        for r in 0..<size {
            for c in 0..<size {
                let v = cells[r][c]?.value
                if c + 1 < size, cells[r][c + 1]?.value == v { return true }
                if r + 1 < size, cells[r + 1][c]?.value == v { return true }
            }
        }
        return false
    }

    // MARK: - Mutation

    /// Places a new tile with the given value on an empty cell and returns it.
    @discardableResult
    mutating func place(value: Int, at position: Position) -> Tile {
        precondition(self[position] == nil, "Cell \(position) is occupied")
        let tile = Tile(id: nextID, value: value)
        nextID += 1
        cells[position.row][position.column] = tile
        return tile
    }

    /// Adds a random tile (2 with 90% probability, 4 with 10%) on a random empty cell.
    /// Returns the tile and its position, or `nil` when the board is full.
    @discardableResult
    mutating func spawnRandomTile<G: RandomNumberGenerator>(using generator: inout G) -> (tile: Tile, position: Position)? {
        let empty = emptyPositions
        guard !empty.isEmpty else { return nil }
        let position = empty[Int.random(in: 0..<empty.count, using: &generator)]
        let value = Int.random(in: 0..<10, using: &generator) == 0 ? 4 : 2
        let tile = place(value: value, at: position)
        return (tile, position)
    }

    /// Performs a move in the given direction. Does not add a new tile.
    func moved(_ direction: Direction) -> MoveResult {
        var result = Board(size: size)
        result.nextID = nextID
        var score = 0
        var merged = Set<Int>()
        var consumed: [ConsumedTile] = []

        for line in 0..<size {
            // Line positions ordered from the edge we are moving towards.
            let positions = linePositions(line, direction)
            let lineTiles = positions.compactMap { self[$0] }

            var output: [Tile] = []
            var index = 0
            while index < lineTiles.count {
                let current = lineTiles[index]
                if index + 1 < lineTiles.count, lineTiles[index + 1].value == current.value {
                    let other = lineTiles[index + 1]
                    let newTile = Tile(id: current.id, value: current.value * 2)
                    consumed.append(ConsumedTile(tile: other, target: positions[output.count]))
                    merged.insert(newTile.id)
                    score += newTile.value
                    output.append(newTile)
                    index += 2
                } else {
                    output.append(current)
                    index += 1
                }
            }
            for (i, tile) in output.enumerated() {
                let p = positions[i]
                result.cells[p.row][p.column] = tile
            }
        }

        let didMove = result.cells != cells
        return MoveResult(board: result, scoreGained: score, moved: didMove, mergedTileIDs: merged, consumedTiles: consumed)
    }

    private func linePositions(_ line: Int, _ direction: Direction) -> [Position] {
        let indices = Array(0..<size)
        switch direction {
        case .left:  return indices.map { Position(row: line, column: $0) }
        case .right: return indices.reversed().map { Position(row: line, column: $0) }
        case .up:    return indices.map { Position(row: $0, column: line) }
        case .down:  return indices.reversed().map { Position(row: $0, column: line) }
        }
    }
}
