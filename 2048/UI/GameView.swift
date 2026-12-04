import SwiftUI

struct GameView: View {
    @State private var model = GameViewModel.launchModel()
    @State private var confirmingNewGame = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
        .onAppear { Haptics.prepare() }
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

    private func startNewGame() {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) {
            model.newGame()
        }
    }

    // MARK: - Layouts

    private var tallLayout: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                HStack(alignment: .center, spacing: 10) {
                    title
                    Spacer()
                    scoreCards
                }
                HStack(spacing: 10) {
                    Spacer()
                    newGameButton
                    SettingsButton()
                }
            }
            .padding(.top, 12)

            Spacer(minLength: 24)
            board
            Spacer(minLength: 24)
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            board
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Pieces

    /// App title: a large "2048" with a small, letter-spaced "PAPER" underneath.
    private var title: some View {
        VStack(alignment: .leading, spacing: -2) {
            Text(verbatim: "2048")
                .font(.system(size: 44, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text(verbatim: "PAPER")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .tracking(6)
                .foregroundStyle(Theme.inkSecondary)
                .padding(.leading, 3)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "2048 Paper"))
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var scoreCards: some View {
        ScoreCard(title: "Score", value: model.score)
            .accessibilityLabel(Text("Score \(model.score)"))
        ScoreCard(title: "Best", value: model.bestScore)
            .accessibilityLabel(Text("Best \(model.bestScore)"))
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
                    .buttonStyle(PillButtonStyle(prominent: true))
                Button("New game") { startNewGame() }
                    .buttonStyle(PillButtonStyle(prominent: false))
            }
        } else if model.isGameOver {
            MessageCard(title: "Game over") {
                Button("Try again") { startNewGame() }
                    .buttonStyle(PillButtonStyle(prominent: true))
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
    let value: Int

    var body: some View {
        VStack(spacing: 1) {
            Text(title)
                .textCase(.uppercase)
                .font(.system(.caption2, design: .rounded, weight: .medium))
                .tracking(1)
                .foregroundStyle(Theme.inkSecondary)
            Text(value, format: .number)
                .font(.system(.title3, design: .rounded, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText(value: Double(value)))
        }
        .frame(minWidth: 76)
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

private struct PillButtonStyle: ButtonStyle {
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

#Preview {
    GameView()
}
