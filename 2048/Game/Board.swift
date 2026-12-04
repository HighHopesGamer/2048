import Foundation

/// Kierunek przesunięcia planszy.
nonisolated enum Direction: CaseIterable, Sendable {
    case up, down, left, right
}

/// Pozycja na planszy (wiersz, kolumna), liczona od lewego górnego rogu.
nonisolated struct Position: Hashable, Codable, Sendable {
    var row: Int
    var column: Int
}

/// Pojedynczy kafelek. `id` jest stabilny między ruchami, żeby widok mógł animować przesunięcia.
nonisolated struct Tile: Identifiable, Hashable, Codable, Sendable {
    let id: Int
    var value: Int
}

/// Kafelek „wchłonięty” przy łączeniu – znika, ale widok może go dosunąć do celu przed usunięciem.
nonisolated struct ConsumedTile: Hashable, Sendable {
    let tile: Tile
    let target: Position
}

/// Wynik jednego ruchu.
nonisolated struct MoveResult: Sendable {
    /// Plansza po ruchu (bez nowego losowego kafelka).
    var board: Board
    /// Punkty zdobyte w tym ruchu (suma wartości nowo powstałych kafelków).
    var scoreGained: Int
    /// Czy ruch cokolwiek zmienił.
    var moved: Bool
    /// Identyfikatory kafelków, które powstały z połączenia (zachowują `id` kafelka bliższego krawędzi).
    var mergedTileIDs: Set<Int>
    /// Kafelki, które zostały wchłonięte w połączeniu.
    var consumedTiles: [ConsumedTile]
}

/// Plansza gry 2048 – czysta logika, bez zależności od UI.
nonisolated struct Board: Hashable, Codable, Sendable {
    static let defaultSize = 4

    let size: Int
    private(set) var cells: [[Tile?]]
    /// Następny wolny identyfikator kafelka.
    private(set) var nextID: Int

    init(size: Int = Board.defaultSize) {
        self.size = size
        self.cells = Array(repeating: Array(repeating: nil, count: size), count: size)
        self.nextID = 1
    }

    /// Tworzy planszę z wartości (0 = puste pole). Przydatne w testach.
    init(values: [[Int]]) {
        precondition(!values.isEmpty && values.allSatisfy { $0.count == values.count }, "Plansza musi być kwadratowa")
        self.init(size: values.count)
        for r in 0..<size {
            for c in 0..<size where values[r][c] != 0 {
                place(value: values[r][c], at: Position(row: r, column: c))
            }
        }
    }

    // MARK: - Odczyt

    subscript(position: Position) -> Tile? {
        cells[position.row][position.column]
    }

    /// Wartości planszy (0 = puste pole).
    var values: [[Int]] {
        cells.map { row in row.map { $0?.value ?? 0 } }
    }

    var emptyPositions: [Position] {
        allPositions.filter { self[$0] == nil }
    }

    var allPositions: [Position] {
        (0..<size).flatMap { r in (0..<size).map { c in Position(row: r, column: c) } }
    }

    /// Wszystkie kafelki z ich pozycjami.
    var tiles: [(tile: Tile, position: Position)] {
        allPositions.compactMap { p in self[p].map { ($0, p) } }
    }

    var maxValue: Int {
        tiles.map(\.tile.value).max() ?? 0
    }

    /// Czy istnieje jakikolwiek ruch zmieniający planszę.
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

    // MARK: - Zmiany

    /// Stawia nowy kafelek o podanej wartości na pustym polu i zwraca go.
    @discardableResult
    mutating func place(value: Int, at position: Position) -> Tile {
        precondition(self[position] == nil, "Pole \(position) jest zajęte")
        let tile = Tile(id: nextID, value: value)
        nextID += 1
        cells[position.row][position.column] = tile
        return tile
    }

    /// Dodaje losowy kafelek (2 z prawdopodobieństwem 90%, 4 – 10%) na losowym pustym polu.
    /// Zwraca pozycję i kafelek albo `nil`, gdy plansza jest pełna.
    @discardableResult
    mutating func spawnRandomTile<G: RandomNumberGenerator>(using generator: inout G) -> (tile: Tile, position: Position)? {
        let empty = emptyPositions
        guard !empty.isEmpty else { return nil }
        let position = empty[Int.random(in: 0..<empty.count, using: &generator)]
        let value = Int.random(in: 0..<10, using: &generator) == 0 ? 4 : 2
        let tile = place(value: value, at: position)
        return (tile, position)
    }

    /// Wykonuje ruch w danym kierunku. Nie dodaje nowego kafelka.
    func moved(_ direction: Direction) -> MoveResult {
        var result = Board(size: size)
        result.nextID = nextID
        var score = 0
        var merged = Set<Int>()
        var consumed: [ConsumedTile] = []

        for line in 0..<size {
            // Pozycje w linii w kolejności od krawędzi, do której przesuwamy.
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
