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

    /// Whether the player's own entry is already one of the top rows.
    var playerIsInTop: Bool { top.contains(where: isPlayer) }

    /// Game Center can take a few minutes to show a newly published score and returns the old one
    /// meanwhile. This puts the player's latest published `score` in place, so they see what they sent.
    /// - Parameter limit: how many top rows the ranking shows.
    /// A rank that cannot be worked out from the top rows is 0 (shown as a dash).
    func including(playerScore score: Int, id: String, name: String, limit: Int) -> RankingSnapshot {
        guard score > 0, score > (player?.score ?? 0) else { return self }
        let others = top.filter { $0.id != id }
        // Players with an equal score keep their place ahead: they got there first.
        let ahead = others.filter { $0.score >= score }.count
        // The rank is exact when someone in the list ends up below the player, or the list holds everyone.
        let exact = others.count < limit || ahead < others.count
        let oldRank = (player?.rank).flatMap { $0 > 0 ? $0 : nil } ?? Int.max
        let rank = exact ? ahead + 1 : (oldRank == Int.max ? 0 : oldRank)
        let entry = RankingEntry(id: id, rank: rank, name: player?.name ?? name, score: score)

        var newTop = others
        if exact {
            // Everyone the player passed moves down one place.
            newTop = others.map { other in
                other.rank >= rank && other.rank < oldRank
                    ? RankingEntry(id: other.id, rank: other.rank + 1, name: other.name, score: other.score)
                    : other
            }
            if rank <= limit { newTop.append(entry) }
            newTop = Array(newTop.sorted { $0.rank < $1.rank }.prefix(limit))
        }
        var snapshot = RankingSnapshot(top: newTop, player: nil)
        snapshot.player = entry
        return snapshot
    }
}

/// Decides when the player's record is worth offering for publishing.
nonisolated enum PublishPolicy {
    /// A record is worth publishing when it is positive and higher than the last published one.
    static func needsPublishing(best: Int, published: Int) -> Bool {
        best > 0 && best > published
    }
}
