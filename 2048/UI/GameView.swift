import SwiftUI

struct GameView: View {
    @State private var model = GameViewModel.launchModel()
    @State private var gameCenter = GameCenter()
    @State private var confirmingNewGame = false
    @State private var showsRanking = false
    @State private var confirmingPublish = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    /// Roomy windows (iPad, wide split view) get larger type and a wider board.
    private var isRegular: Bool { horizontalSizeClass == .regular }

    var body: some View {
        GeometryReader { proxy in
            // Wide screens (e.g. the unfolded iPhone Duo) get a side-by-side layout,
            // so the board sits on one half and never straddles the fold.
            if proxy.size.width > proxy.size.height * 1.2 {
                wideLayout
            } else {
                tallLayout
            }
        }
        .background { PaperBackground() }
        .contentShape(Rectangle())
        .gesture(swipeGesture)
        .confirmationDialog("Start a new game?", isPresented: $confirmingNewGame, titleVisibility: .visible) {
            Button("New game", role: .destructive) { startNewGame() }
        } message: {
            Text("Your current score will be lost.")
        }
        .alert("Publish your record?", isPresented: $confirmingPublish) {
            Button("Publish") { publishRecord() }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("Your record of \(model.bestScore) points will appear in the world ranking as \(gameCenter.playerName ?? "")."
            )
        }
        .sheet(isPresented: $showsRanking) {
            RankingView(
                gameCenter: gameCenter,
                unpublishedRecord: model.hasUnpublishedRecord ? model.bestScore : nil,
                publish: publishRecord
            )
                // On iPad a fixed height fits the ten rows plus the player's own row,
                // instead of a tall, mostly empty card.
                .presentationDetents(isRegular ? [.height(600)] : [.medium, .large])
                .presentationBackground { PaperBackground() }
        }
        .onAppear { Haptics.prepare() }
        .task {
            gameCenter.knownPlayerScore = model.publishedScore
            gameCenter.onPlayerScoreLoaded = { [model] score in model.markPublished(score) }
            gameCenter.start()
            #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            if arguments.contains("-demoRankingSheet") {
                try? await Task.sleep(for: .milliseconds(600))
                showsRanking = true
            } else if arguments.contains("-demoPublish") {
                try? await Task.sleep(for: .milliseconds(600))
                confirmingPublish = true
            }
            #endif
        }
        .task(id: model.moveCount) {
            // Drop the absorbed tiles once they have slid into their merge target.
            guard !model.ghostTiles.isEmpty else { return }
            try? await Task.sleep(for: .milliseconds(130))
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { model.clearGhostTiles() }
        }
    }

    // MARK: - Actions

    private func perform(_ direction: Direction) {
        let outcome = withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) {
            model.move(direction)
        }
        if let outcome {
            Haptics.play(for: outcome)
        }
    }

    /// "My best" was tapped: offer to publish a new record, otherwise show the ranking.
    private func offerPublishing() {
        if model.hasUnpublishedRecord, gameCenter.signIn == .signedIn {
            confirmingPublish = true
        } else {
            showsRanking = true
        }
    }

    private func publishRecord() {
        let score = model.bestScore
        Task {
            if await gameCenter.publish(score) {
                model.markPublished(score)
                Haptics.success()
                showsRanking = true
            }
        }
    }

    private func startNewGame() {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) {
            model.newGame()
        }
    }

    // MARK: - Layouts

    private var tallHeader: some View {
        VStack(spacing: isRegular ? 20 : 14) {
            HStack(alignment: .center, spacing: 10) {
                title
                Spacer()
                newGameButton
                SettingsButton()
            }
            HStack(spacing: isRegular ? 14 : 8) { scoreCards }
        }
    }

    @ViewBuilder
    private var tallLayout: some View {
        if isRegular {
            // iPad: header and board form one centered block, so nothing floats far apart.
            VStack(spacing: 40) {
                tallHeader
                board
            }
            .dynamicTypeSize(.xxLarge ... .accessibility2)
            .padding(.horizontal, 32)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 0) {
                tallHeader
                    .padding(.top, 12)
                Spacer(minLength: 24)
                board
                Spacer(minLength: 24)
            }
            .padding(.horizontal, 20)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var wideLayout: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 20) {
                title
                HStack(spacing: 10) { scoreCards }
                HStack(spacing: 10) {
                    newGameButton
                    SettingsButton()
                }
            }
            .dynamicTypeSize(isRegular ? DynamicTypeSize.xLarge ... .accessibility2 : DynamicTypeSize.xSmall ... .accessibility5)
            .frame(maxWidth: 460)
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            board
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Pieces

    /// App title: a large "2048" with a small, letter-spaced "RANKED" underneath.
    private var title: some View {
        VStack(alignment: .leading, spacing: -2) {
            Text(verbatim: "2048")
                .font(.system(size: isRegular ? 60 : 44, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text(verbatim: "RANKED")
                .font(.system(size: isRegular ? 16 : 13, weight: .medium, design: .rounded))
                .tracking(6)
                .foregroundStyle(Theme.inkSecondary)
                .padding(.leading, 3)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "2048 Ranked"))
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var scoreCards: some View {
        ScoreCard(title: "Score", value: model.score)
            .accessibilityLabel(Text("Score \(model.score)"))
        Button(action: offerPublishing) {
            ScoreCard(title: "My best", value: model.bestScore, badge: model.hasUnpublishedRecord ? "arrow.up.circle" : nil)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("My best \(model.bestScore)"))
        .accessibilityHint(Text("Publishes your record to the world ranking"))
        Button { showsRanking = true } label: {
            ScoreCard(title: "World best", value: gameCenter.worldRecord, badge: "globe")
        }
        .buttonStyle(.plain)
        .accessibilityLabel(gameCenter.worldRecord.map { Text("World best \($0)") } ?? Text("World best"))
        .accessibilityHint(Text("Shows the world ranking"))
    }

    private var newGameButton: some View {
        Button {
            if model.needsNewGameConfirmation {
                confirmingNewGame = true
            } else {
                startNewGame()
            }
        } label: {
            Text("New game")
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(Theme.card, in: Capsule())
                .foregroundStyle(Theme.ink)
        }
        .buttonStyle(.plain)
    }

    private var board: some View {
        BoardView(
            board: model.game.board,
            ghostTiles: model.ghostTiles,
            mergeTokens: reduceMotion ? [:] : model.mergeTokens
        )
            .overlay {
                messageOverlay
                    .animation(.easeInOut(duration: 0.25), value: model.showsWinMessage)
                    .animation(.easeInOut(duration: 0.25), value: model.isGameOver)
                    .animation(.easeInOut(duration: 0.25), value: model.hasUnpublishedRecord)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Board"))
            .accessibilityActions {
                Button("Move up") { perform(.up) }
                Button("Move down") { perform(.down) }
                Button("Move left") { perform(.left) }
                Button("Move right") { perform(.right) }
            }
    }

    // MARK: - Win / game over

    @ViewBuilder
    private var messageOverlay: some View {
        if model.showsWinMessage {
            MessageCard(title: "You reached 2048!") {
                Button("Keep playing") { withAnimation { model.continuePlaying() } }
                    .buttonStyle(CapsuleButtonStyle(prominent: true))
                Button("New game") { startNewGame() }
                    .buttonStyle(CapsuleButtonStyle(prominent: false))
            }
        } else if model.isGameOver, model.setNewRecord, model.hasUnpublishedRecord {
            MessageCard(title: "New record!") {
                Button("Publish record") {
                    if gameCenter.signIn == .signedIn { confirmingPublish = true } else { showsRanking = true }
                }
                .buttonStyle(CapsuleButtonStyle(prominent: true))
                Button("Try again") { startNewGame() }
                    .buttonStyle(CapsuleButtonStyle(prominent: false))
            }
        } else if model.isGameOver {
            MessageCard(title: "Game over") {
                Button("Try again") { startNewGame() }
                    .buttonStyle(CapsuleButtonStyle(prominent: true))
            }
        }
    }

    // MARK: - Gestures

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 24)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                guard max(abs(dx), abs(dy)) > 24 else { return }
                if abs(dx) > abs(dy) {
                    perform(dx > 0 ? .right : .left)
                } else {
                    perform(dy > 0 ? .down : .up)
                }
            }
    }
}

// MARK: - Components

private struct ScoreCard: View {
    let title: LocalizedStringKey
    /// `nil` shows a dash, e.g. before the world ranking has loaded.
    let value: Int?
    /// Optional SF Symbol before the title, marking a card that can be tapped.
    var badge: String? = nil

    var body: some View {
        VStack(spacing: 1) {
            HStack(spacing: 3) {
                if let badge {
                    Image(systemName: badge)
                        .imageScale(.small)
                        .fontWeight(.semibold)
                }
                Text(title)
                    .textCase(.uppercase)
                    .tracking(1)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .allowsTightening(true)
            }
            .font(.system(.caption2, design: .rounded, weight: .medium))
            .foregroundStyle(Theme.inkSecondary)
            Group {
                if let value {
                    Text(value, format: .number)
                        .contentTransition(.numericText(value: Double(value)))
                } else {
                    Text(verbatim: "–")
                }
            }
            .font(.system(.title3, design: .rounded, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(Theme.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)

        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .ignore)
    }
}

private struct MessageCard<Buttons: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let buttons: Buttons

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Theme.paper.opacity(0.82))
            VStack(spacing: 18) {
                Text(title)
                    .font(.system(.title, design: .rounded, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                VStack(spacing: 10) { buttons }
            }
            .padding(24)
        }
        .transition(.opacity)
    }
}

#Preview {
    GameView()
}
