import Foundation

/// One row of the world ranking.
nonisolated struct RankingEntry: Identifiable, Equatable, Sendable {
    let id: String
    let rank: Int
    let name: String
    let score: Int
}

/// What the world ranking view shows: the top of the board plus the local player's own entry.
nonisolated struct RankingSnapshot: Equatable, Sendable {
    var top: [RankingEntry]
    /// The local player's entry, or `nil` if they have not published a score yet.
    var player: RankingEntry?

    /// Game Center returns an entry for the local player even before they publish anything,
    /// with rank 0 and score 0. Such an entry is not a place in the ranking, so it is dropped.
    init(top: [RankingEntry], player: RankingEntry?) {
        self.top = top
        self.player = player.flatMap { $0.rank > 0 ? $0 : nil }
    }

    /// The best score in the world, if anyone has published one.
    var worldRecord: Int? { top.first?.score }

    /// Whether a top row belongs to the local player, so the view can highlight it.
    func isPlayer(_ entry: RankingEntry) -> Bool { entry.id == player?.id }
}

/// Decides when the player's record is worth offering for publishing.
nonisolated enum PublishPolicy {
    /// A record is worth publishing when it is positive and higher than the last published one.
    static func needsPublishing(best: Int, published: Int) -> Bool {
        best > 0 && best > published
    }
}
