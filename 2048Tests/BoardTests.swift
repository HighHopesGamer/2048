import Foundation
import Testing
@testable import _048

@Suite("Ruch i łączenie kafelków")
struct BoardMoveTests {
    /// Ruch w lewo jednego wiersza (pozostałe puste).
    private func left(_ row: [Int]) -> (values: [Int], score: Int, moved: Bool) {
        let empty = [0, 0, 0, 0]
        let board = Board(values: [row, empty, empty, empty])
        let result = board.moved(.left)
        return (result.board.values[0], result.scoreGained, result.moved)
    }

    @Test("2 2 2 2 w lewo → 4 4 _ _")
    func fourEqual() {
        let r = left([2, 2, 2, 2])
        #expect(r.values == [4, 4, 0, 0])
        #expect(r.score == 8)
    }

    @Test("2 2 4 _ w lewo → 4 4 _ _ (każdy kafelek łączy się najwyżej raz)")
    func noDoubleMerge() {
        let r = left([2, 2, 4, 0])
        #expect(r.values == [4, 4, 0, 0])
        #expect(r.score == 4)
    }

    @Test("2 2 2 _ w lewo → 4 2 _ _ (łączenie od strony ruchu)")
    func mergeFromMoveSide() {
        let r = left([2, 2, 2, 0])
        #expect(r.values == [4, 2, 0, 0])
    }

    @Test("_ 2 2 2 w prawo → _ _ 2 4")
    func mergeFromMoveSideRight() {
        let empty = [0, 0, 0, 0]
        let board = Board(values: [[0, 2, 2, 2], empty, empty, empty])
        #expect(board.moved(.right).board.values[0] == [0, 0, 2, 4])
    }

    @Test("Przesunięcie bez łączenia")
    func slideOnly() {
        let r = left([0, 2, 0, 4])
        #expect(r.values == [2, 4, 0, 0])
        #expect(r.score == 0)
        #expect(r.moved)
    }

    @Test("Łączenie przez puste pola: 2 _ _ 2 → 4 _ _ _")
    func mergeAcrossGaps() {
        #expect(left([2, 0, 0, 2]).values == [4, 0, 0, 0])
    }

    @Test("4 4 8 8 w lewo → 8 16 _ _")
    func twoPairs() {
        let r = left([4, 4, 8, 8])
        #expect(r.values == [8, 16, 0, 0])
        #expect(r.score == 24)
    }

    @Test("Ruch, który nic nie zmienia, nie jest ruchem")
    func noChange() {
        let r = left([2, 4, 8, 16])
        #expect(!r.moved)
        #expect(r.values == [2, 4, 8, 16])
    }

    @Test("Ruch w górę i w dół działa na kolumnach")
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

    @Test("Połączony kafelek zachowuje id kafelka bliższego krawędzi")
    func stableIDs() {
        let board = Board(values: [[2, 2, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]])
        let leading = board[Position(row: 0, column: 0)]!
        let trailing = board[Position(row: 0, column: 1)]!
        let result = board.moved(.left)
        #expect(result.board[Position(row: 0, column: 0)]?.id == leading.id)
        #expect(result.mergedTileIDs == [leading.id])
        #expect(result.consumedTiles == [ConsumedTile(tile: trailing, target: Position(row: 0, column: 0))])
    }

    @Test("Przesunięty kafelek zachowuje id")
    func slidIDs() {
        let board = Board(values: [[0, 0, 0, 8], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]])
        let tile = board[Position(row: 0, column: 3)]!
        #expect(board.moved(.left).board[Position(row: 0, column: 0)]?.id == tile.id)
    }
}

@Suite("Stan gry")
struct GameModelTests {
    @Test("Nowa gra ma dwa kafelki o wartości 2 lub 4")
    func newGame() {
        var rng = SeededGenerator(seed: 1)
        let game = GameModel(using: &rng)
        #expect(game.board.tiles.count == 2)
        #expect(game.board.tiles.allSatisfy { [2, 4].contains($0.tile.value) })
        #expect(game.score == 0)
    }

    @Test("Ruch bez zmian nie dodaje kafelka ani punktów")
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

    @Test("Ruch ze zmianą dodaje dokładnie jeden kafelek i nalicza punkty")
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

    @Test("Nowe kafelki: ok. 90% dwójek i 10% czwórek")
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

    @Test("Osiągnięcie 2048 to wygrana, a „Graj dalej” pozwala kontynuować")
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

    @Test("Koniec gry: pełna plansza bez możliwych połączeń")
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

    @Test("Ruch kończący grę jest zgłaszany")
    func moveIntoGameOver() {
        // Po ruchu w lewo 2 2 łączą się w 4, a jedyne wolne pole zajmuje nowy kafelek.
        var rng = SeededGenerator(seed: 5)
        var game = GameModel(board: Board(values: [
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128],
            [64, 128, 2, 2],
        ]))
        let outcome = game.move(.left, using: &rng)
        // Wiersz 4: 64 128 4 _ → nowy kafelek (2 lub 4) na ostatnim polu.
        #expect(game.board.emptyPositions.isEmpty)
        let last = game.board.values[3]
        let expectedOver = last[3] != 4 // jeśli wypadła 4, to 4 4 da się połączyć
        #expect(outcome?.isGameOver == expectedOver)
        #expect(game.isGameOver == expectedOver)
    }

    @Test("Stan gry da się zapisać i odczytać (Codable)")
    func codable() throws {
        var rng = SeededGenerator(seed: 6)
        var game = GameModel(using: &rng)
        game.move(.left, using: &rng)
        game.move(.up, using: &rng)
        let data = try JSONEncoder().encode(game)
        let decoded = try JSONDecoder().decode(GameModel.self, from: data)
        #expect(decoded == game)
    }

    @Test("Generator z ziarnem jest deterministyczny")
    func deterministic() {
        var a = SeededGenerator(seed: 7)
        var b = SeededGenerator(seed: 7)
        #expect(GameModel(using: &a) == GameModel(using: &b))
    }
}
