import SwiftUI

/// The 4×4 board: empty cells underneath, tiles positioned on top by their stable IDs.
struct BoardView: View {
    let board: Board

    private let spacingRatio: CGFloat = 0.03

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

                ForEach(board.tiles, id: \.tile.id) { item in
                    TileView(value: item.tile.value, side: cell)
                        .offset(offset(for: item.position, cell: cell, spacing: spacing))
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
