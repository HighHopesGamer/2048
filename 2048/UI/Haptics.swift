import UIKit

/// Haptic feedback for game events: light on every move, stronger for big merges,
/// a clear notification when the game is won or over.
@MainActor
enum Haptics {
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private static let notification = UINotificationFeedbackGenerator()

    static func prepare() {
        light.prepare()
        medium.prepare()
    }

    /// A short confirmation, e.g. after a record was published.
    static func success() {
        notification.notificationOccurred(.success)
    }

    static func play(for outcome: MoveOutcome) {
        if outcome.justWon {
            notification.notificationOccurred(.success)
        } else if outcome.isGameOver {
            notification.notificationOccurred(.error)
        } else if outcome.highestMerge >= 512 {
            rigid.impactOccurred(intensity: 1)
        } else if outcome.highestMerge >= 128 {
            medium.impactOccurred(intensity: 0.8)
        } else if outcome.highestMerge > 0 {
            light.impactOccurred(intensity: 0.8)
        } else {
            light.impactOccurred(intensity: 0.5)
        }
        prepare()
    }
}
