import SwiftUI

/// The 4×4 board: empty cells underneath, tiles positioned on top by their stable IDs.
struct BoardView: View {
    let board: Board
    /// Tiles absorbed by the latest merges, drawn under the live tiles while they slide in.
    var ghostTiles: [ConsumedTile] = []
    /// Per tile ID, a token that changes whenever that tile merges (drives the pulse).
    var mergeTokens: [Int: Int] = [:]

    private let spacingRatio: CGFloat = 0.03

    /// One drawable tile: either live on the board or a ghost sliding into a merge.
    private struct RenderedTile: Identifiable {
        let id: Int
        let value: Int
        let position: Position
        let isGhost: Bool
    }

    /// Live tiles and ghosts share one `ForEach`, so a tile that becomes a ghost keeps
    /// its identity and animates from its old cell to the merge target.
    private var renderedTiles: [RenderedTile] {
        ghostTiles.map { RenderedTile(id: $0.tile.id, value: $0.tile.value, position: $0.target, isGhost: true) }
            + board.tiles.map { RenderedTile(id: $0.tile.id, value: $0.tile.value, position: $0.position, isGhost: false) }
    }

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let spacing = side * spacingRatio
            let cell = (side - spacing * CGFloat(board.size + 1)) / CGFloat(board.size)

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: cell * 0.16, style: .continuous)
                    .fill(Theme.board)

                ForEach(board.allPositions, id: \.self) { position in
                    RoundedRectangle(cornerRadius: cell * 0.14, style: .continuous)
                        .fill(Theme.emptyCell)
                        .frame(width: cell, height: cell)
                        .offset(offset(for: position, cell: cell, spacing: spacing))
                }

                ForEach(renderedTiles) { item in
                    TileView(value: item.value, side: cell, mergeToken: mergeTokens[item.id] ?? 0)
                        .offset(offset(for: item.position, cell: cell, spacing: spacing))
                        .zIndex(item.isGhost ? 0 : 1)
                        .accessibilityHidden(item.isGhost)
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.1, anchor: .center)
                                .combined(with: .opacity)
                                .animation(.easeOut(duration: 0.12).delay(0.09)),
                            removal: .identity
                        ))
                }
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func offset(for position: Position, cell: CGFloat, spacing: CGFloat) -> CGSize {
        CGSize(
            width: spacing + CGFloat(position.column) * (cell + spacing),
            height: spacing + CGFloat(position.row) * (cell + spacing)
        )
    }
}

struct TileView: View {
    let value: Int
    let side: CGFloat
    var mergeToken = 0

    var body: some View {
        RoundedRectangle(cornerRadius: side * 0.14, style: .continuous)
            .fill(Theme.tileBackground(value))
            .overlay {
                if Theme.isBlackTile(value) {
                    RoundedRectangle(cornerRadius: side * 0.14, style: .continuous)
                        .strokeBorder(Theme.blackTileOutline, lineWidth: 1)
                }
            }
            .overlay {
                Text(verbatim: "\(value)")
                    .font(.system(size: side * fontScale, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.tileForeground(value))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .padding(.horizontal, side * 0.06)
            }
            .frame(width: side, height: side)
            // A soft pulse after the slide finishes, only when this tile merged.
            .keyframeAnimator(initialValue: 1.0, trigger: mergeToken) { content, scale in
                content.scaleEffect(scale)
            } keyframes: { _ in
                LinearKeyframe(1.0, duration: 0.08)
                CubicKeyframe(1.12, duration: 0.07)
                CubicKeyframe(1.0, duration: 0.09)
            }
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: "\(value)"))
    }

    private var fontScale: CGFloat {
        switch String(value).count {
        case ...2: 0.44
        case 3: 0.36
        case 4: 0.29
        default: 0.24
        }
    }
}
