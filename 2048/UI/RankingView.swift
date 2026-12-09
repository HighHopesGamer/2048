import SwiftUI

/// The world ranking: the top ten players, a divider, then the player's own place.
struct RankingView: View {
    let gameCenter: GameCenter
    /// The player's record that is not in the ranking yet, or `nil` when there is nothing to publish.
    let unpublishedRecord: Int?
    let publish: () -> Void
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("World ranking")
                    .font(.system(.title2, design: .rounded, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Label("Game Center", systemImage: "gamecontroller")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(Theme.inkSecondary)
            }

            // In a resizable iPhone sheet the list sticks to the top; an iPad form sheet
            // fits its height to the content instead.
            content
                .frame(maxWidth: .infinity, maxHeight: horizontalSizeClass == .regular ? nil : .infinity, alignment: .top)
        }
        .padding(.horizontal, 22)
        .padding(.top, 26)
        .padding(.bottom, 12)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
        .task { await gameCenter.loadRanking() }
    }

    @ViewBuilder
    private var content: some View {
        switch gameCenter.signIn {
        case .checking:
            ProgressView().frame(maxWidth: .infinity).padding(.top, 30)
        case .available:
            SignInPrompt(
                message: "Sign in to Game Center to see the world ranking and publish your record.",
                action: gameCenter.presentSignIn
            )
        case .unavailable:
            SignInPrompt(
                message: "Game Center isn't available right now. Make sure you're online and signed in under Settings › Game Center.",
                action: nil
            )
        case .signedIn:
            ranking
        }
    }

    @ViewBuilder
    private var ranking: some View {
        switch gameCenter.ranking {
        case .idle, .loading:
            ProgressView().frame(maxWidth: .infinity).padding(.top, 30)
        case .failed:
            VStack(spacing: 14) {
                Text("Couldn't load the ranking. Check your connection and try again.")
                    .multilineTextAlignment(.center)
                Button("Retry") { Task { await gameCenter.loadRanking() } }
                    .buttonStyle(CapsuleButtonStyle(prominent: false))
            }
            .font(.system(.body, design: .rounded))
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity)
            .padding(.top, 24)
        case .loaded(let snapshot):
            RankingList(
                snapshot: snapshot,
                offer: unpublishedRecord.map { score in
                    PublishPrompt(
                        score: score,
                        playerName: gameCenter.playerName ?? "",
                        isPublishing: gameCenter.isPublishing,
                        failed: gameCenter.publishFailed,
                        publish: publish
                    )
                }
            )
        }
    }
}

private struct RankingList: View {
    let snapshot: RankingSnapshot
    /// Shown below the line when the player has a record to publish.
    let offer: PublishPrompt?

    var body: some View {
        VStack(spacing: 2) {
            // Scroll only when the top list does not fit, so the player's row stays right below it.
            ViewThatFits(in: .vertical) {
                topRows
                ScrollView { topRows }
                    .scrollBounceBehavior(.basedOnSize)
            }

            // The player's own place stays pinned below the line, even when the sheet is small,
            // unless it is already one of the top rows.
            let showsPlayerRow = snapshot.player != nil && !snapshot.playerIsInTop
            if showsPlayerRow || offer != nil || snapshot.player == nil {
                Rectangle()
                    .fill(Theme.inkSecondary.opacity(0.45))
                    .frame(height: 1)
                    .padding(.vertical, 8)
                    .accessibilityHidden(true)
            }

            if showsPlayerRow, let player = snapshot.player {
                RankingRow(entry: player, isPlayer: true)
            }
            if let offer {
                offer
            } else if snapshot.player == nil {
                Text("Set a record to appear in the ranking.")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(Theme.inkSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10)
            }
        }
    }
}

extension RankingList {
    private var topRows: some View {
        VStack(spacing: 2) {
            if snapshot.top.isEmpty {
                Text("No scores yet. Publish yours and be the first!")
                    .font(.system(.body, design: .rounded))
                    .foregroundStyle(Theme.inkSecondary)
                    .padding(.vertical, 16)
            }
            ForEach(snapshot.top) { entry in
                RankingRow(entry: entry, isPlayer: snapshot.isPlayer(entry))
            }
        }
    }
}

private struct RankingRow: View {
    let entry: RankingEntry
    let isPlayer: Bool

    var body: some View {
        HStack(spacing: 10) {
            Text(entry.rank > 0 ? entry.rank.formatted() : "–")
                .foregroundStyle(Theme.inkSecondary)
                .frame(minWidth: 34, alignment: .leading)
            Text(verbatim: entry.name)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 12)
            Text(entry.score, format: .number)
                .fontWeight(.semibold)
        }
        .font(.system(.body, design: .rounded, weight: isPlayer ? .semibold : .regular))
        .monospacedDigit()
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            isPlayer ? Theme.card : .clear,
            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Place \(entry.rank), \(entry.name), \(entry.score) points"))
    }
}

/// Offers to publish a record that is not in the ranking yet. Tapping the button is the confirmation.
private struct PublishPrompt: View {
    let score: Int
    let playerName: String
    let isPublishing: Bool
    let failed: Bool
    let publish: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text("Your record, \(score), isn't in the ranking yet.")
                .font(.system(.body, design: .rounded))
                .foregroundStyle(Theme.ink)
            Button(action: publish) {
                ZStack {
                    Text("Publish record").opacity(isPublishing ? 0 : 1)
                    if isPublishing { ProgressView().tint(Theme.paper) }
                }
            }
            .buttonStyle(CapsuleButtonStyle(prominent: true))
            .disabled(isPublishing)
            Text(failed ? "Couldn't publish your record. Check your connection and try again." : "It will appear as \(playerName).")
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(Theme.inkSecondary)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .padding(.top, 10)
    }
}

private struct SignInPrompt: View {
    let message: LocalizedStringKey
    let action: (() -> Void)?

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(Theme.inkSecondary)
            Text(message)
                .font(.system(.body, design: .rounded))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let action {
                Button("Sign in to Game Center", action: action)
                    .buttonStyle(CapsuleButtonStyle(prominent: true))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 24)
    }
}

/// Rounded, paper-colored button used across the app.
struct CapsuleButtonStyle: ButtonStyle {
    let prominent: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.body, design: .rounded, weight: .semibold))
            .frame(minWidth: 160)
            .padding(.vertical, 11)
            .padding(.horizontal, 20)
            .background(prominent ? Theme.ink : Theme.card, in: Capsule())
            .foregroundStyle(prominent ? Theme.paper : Theme.ink)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
