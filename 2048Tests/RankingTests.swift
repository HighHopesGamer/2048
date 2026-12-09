import Foundation
import Testing
@testable import _048

@Suite("World ranking")
struct RankingTests {
    private func makeStore() -> GameStore {
        GameStore(defaults: UserDefaults(suiteName: "tests.\(UUID().uuidString)")!)
    }

    private func entry(_ rank: Int, _ score: Int, id: String? = nil) -> RankingEntry {
        RankingEntry(id: id ?? "p\(rank)", rank: rank, name: "Player \(rank)", score: score)
    }

    @Test("A record is offered for publishing only when it beats the published one",
          arguments: [(0, 0, false), (100, 0, true), (100, 100, false), (100, 200, false), (300, 200, true)])
    func publishPolicy(best: Int, published: Int, expected: Bool) {
        #expect(PublishPolicy.needsPublishing(best: best, published: published) == expected)
    }

    @Test("World record is the top score; the player is recognised in the top list")
    func snapshot() {
        let me = entry(2, 500, id: "me")
        let snapshot = RankingSnapshot(top: [entry(1, 900), me, entry(3, 100)], player: me)
        #expect(snapshot.worldRecord == 900)
        #expect(snapshot.isPlayer(me))
        #expect(!snapshot.isPlayer(entry(1, 900)))
        #expect(RankingSnapshot(top: [], player: nil).worldRecord == nil)
    }

    @Test("Published score is stored and never goes down")
    func publishedScore() {
        let store = makeStore()
        store.save(GameModel(board: Board(values: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
        ])))
        let model = GameViewModel(store: store)
        #expect(!model.hasUnpublishedRecord)

        model.move(.left)
        #expect(model.bestScore == 4)
        #expect(model.setNewRecord)
        #expect(model.hasUnpublishedRecord)

        model.markPublished(4)
        #expect(!model.hasUnpublishedRecord)
        #expect(store.publishedScore == 4)

        model.markPublished(2)
        #expect(store.publishedScore == 4)
        #expect(GameViewModel(store: store).publishedScore == 4)
    }

    @Test("A new game does not count as a new record until it beats the old one")
    func newGameRecord() {
        let store = makeStore()
        store.bestScore = 1000
        let model = GameViewModel(store: store)
        model.newGame()
        #expect(!model.setNewRecord)
    }

    @Test("An unranked player entry (rank 0, before publishing) is not shown as a place")
    func unrankedPlayerIsDropped() {
        let unranked = RankingEntry(id: "me", rank: 0, name: "HighHopesGamer", score: 0)
        #expect(RankingSnapshot(top: [], player: unranked).player == nil)

        let ranked = RankingEntry(id: "me", rank: 7, name: "HighHopesGamer", score: 624)
        #expect(RankingSnapshot(top: [], player: ranked).player == ranked)
    }

    @Test("A just-published score replaces the stale one Game Center still returns")
    func publishedScoreOverridesStaleEntry() {
        let stale = RankingEntry(id: "me", rank: 1, name: "HighHopesGamer", score: 624)
        let snapshot = RankingSnapshot(top: [stale], player: stale)
            .including(playerScore: 728, id: "me", name: "HighHopesGamer", limit: 10)
        #expect(snapshot.top.map(\.score) == [728])
        #expect(snapshot.player?.score == 728)
        #expect(snapshot.player?.rank == 1)
        #expect(snapshot.worldRecord == 728)
        #expect(snapshot.playerIsInTop)
    }

    @Test("A published score moves the player up and the passed players down")
    func publishedScoreReorders() {
        let top = [
            RankingEntry(id: "a", rank: 1, name: "A", score: 900),
            RankingEntry(id: "b", rank: 2, name: "B", score: 700),
            RankingEntry(id: "me", rank: 3, name: "Me", score: 600),
        ]
        let snapshot = RankingSnapshot(top: top, player: top[2])
            .including(playerScore: 800, id: "me", name: "Me", limit: 10)
        #expect(snapshot.top.map(\.id) == ["a", "me", "b"])
        #expect(snapshot.top.map(\.rank) == [1, 2, 3])
    }

    @Test("Without any entry yet, the published score appears in the ranking")
    func publishedScoreWithoutEntry() {
        let snapshot = RankingSnapshot(top: [], player: nil)
            .including(playerScore: 624, id: "me", name: "Me", limit: 10)
        #expect(snapshot.top.map(\.score) == [624])
        #expect(snapshot.player?.rank == 1)
    }

    @Test("Below a full top list the rank is unknown, and an older, higher entry wins")
    func publishedScoreBelowFullTop() {
        let top = (1...10).map { RankingEntry(id: "p\($0)", rank: $0, name: "P", score: 10_000 - $0) }
        let below = RankingSnapshot(top: top, player: nil)
            .including(playerScore: 500, id: "me", name: "Me", limit: 10)
        #expect(below.top == top)
        #expect(below.player?.rank == 0)

        let higher = RankingEntry(id: "me", rank: 40, name: "Me", score: 900)
        let kept = RankingSnapshot(top: top, player: higher)
            .including(playerScore: 500, id: "me", name: "Me", limit: 10)
        #expect(kept.player == higher)
    }
}
