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
}
