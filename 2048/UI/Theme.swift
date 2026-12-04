import SwiftUI
import UIKit

extension Color {
    /// A color that adapts to the current light/dark appearance.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

/// E-ink inspired palette: matte paper, muted inks that grow bolder with tile value.
enum Theme {
    // MARK: - Surfaces

    static let paper = Color(light: 0xF2EEE5, dark: 0x1E1D1B)
    static let board = Color(light: 0xE2DCCF, dark: 0x2E2C29)
    static let emptyCell = Color(light: 0xEBE6DB, dark: 0x3A3834)
    static let card = Color(light: 0xE7E1D5, dark: 0x34322E)
    static let ink = Color(light: 0x4E4840, dark: 0xE4DED2)
    static let inkSecondary = Color(light: 0x857D70, dark: 0x8F897E)

    // MARK: - Tiles

    private struct TileColors {
        let background: Color
        let foreground: Color
    }

    private static let tiles: [Int: TileColors] = [
        2: .init(background: Color(light: 0xDFE6D3, dark: 0x3A4235), foreground: Color(light: 0x4A5A3E, dark: 0xD5E0C6)),
        4: .init(background: Color(light: 0xCCDBBB, dark: 0x434D3A), foreground: Color(light: 0x3F5233, dark: 0xD9E6C6)),
        8: .init(background: Color(light: 0xF1E7B6, dark: 0x565030), foreground: Color(light: 0x6A5A1E, dark: 0xF2E7B8)),
        16: .init(background: Color(light: 0xEAD39A, dark: 0x5E4F2C), foreground: Color(light: 0x634C14, dark: 0xF0DDAA)),
        32: .init(background: Color(light: 0xE9BE96, dark: 0x634A35), foreground: Color(light: 0x6B3F1C, dark: 0xF1D0B0)),
        64: .init(background: Color(light: 0xE2A48B, dark: 0x6B4537), foreground: Color(light: 0x6B2E1C, dark: 0xF3C6B2)),
        128: .init(background: Color(light: 0xD7867B, dark: 0x76413C), foreground: Color(light: 0xFFF6F0, dark: 0xF6CFC8)),
        256: .init(background: Color(light: 0xC76668, dark: 0x813B40), foreground: Color(light: 0xFFF4F0, dark: 0xF8D5D3)),
        512: .init(background: Color(light: 0xB04E5B, dark: 0x863446), foreground: Color(light: 0xFFF1F1, dark: 0xF9D2DA)),
        1024: .init(background: Color(light: 0x934A72, dark: 0x763A5E), foreground: Color(light: 0xFBEFF6, dark: 0xF3D3E6)),
        2048: .init(background: Color(light: 0x76508F, dark: 0x5F3F7D), foreground: Color(light: 0xF7F0FF, dark: 0xE7DAF8)),
        4096: .init(background: Color(light: 0x574684, dark: 0x4A3D72), foreground: Color(light: 0xF2EEFF, dark: 0xDCD6F5)),
    ]

    /// 8192 and above: an ink-black tile.
    private static let blackTile = TileColors(
        background: Color(light: 0x1E1D1B, dark: 0x0E0D0C),
        foreground: Color(light: 0xF2EEE5, dark: 0xE4DED2)
    )

    /// Thin outline that keeps the black tile visible on dark paper.
    static let blackTileOutline = Color(light: 0x1E1D1B, dark: 0x4A4740)

    static func tileBackground(_ value: Int) -> Color {
        (tiles[value] ?? blackTile).background
    }

    static func tileForeground(_ value: Int) -> Color {
        (tiles[value] ?? blackTile).foreground
    }

    static func isBlackTile(_ value: Int) -> Bool {
        tiles[value] == nil
    }
}
