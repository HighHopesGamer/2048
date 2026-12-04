// Generates the 1024×1024 app icon PNGs (light, dark, tinted) from the game's palette.
// Usage: swift tools/IconGenerator.swift <output-dir> [variant]
// Variants: tile (default), board, ink
import AppKit
import CoreGraphics
import CoreText

let size: CGFloat = 1024

func color(_ hex: UInt32, alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

func roundedFont(size: CGFloat, weight: NSFont.Weight) -> CTFont {
    let base = NSFont.systemFont(ofSize: size, weight: weight)
    let descriptor = base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor
    return (NSFont(descriptor: descriptor, size: size) ?? base) as CTFont
}

func drawText(_ text: String, in ctx: CGContext, center: CGPoint, font: CTFont, color fill: CGColor) {
    let attributes: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): fill,
    ]
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
    let bounds = CTLineGetImageBounds(line, ctx)
    ctx.textPosition = CGPoint(x: center.x - bounds.width / 2 - bounds.minX, y: center.y - bounds.height / 2 - bounds.minY)
    CTLineDraw(line, ctx)
}

/// Subtle paper grain, deterministic.
func drawGrain(in ctx: CGContext, dark: Bool) {
    var state: UInt64 = 2048
    func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    for _ in 0..<60_000 {
        let x = CGFloat(next() % 1024), y = CGFloat(next() % 1024)
        let a = CGFloat(next() % 100) / 100 * (dark ? 0.05 : 0.06)
        ctx.setFillColor(dark ? CGColor(gray: 1, alpha: a) : CGColor(gray: 0, alpha: a))
        ctx.fill(CGRect(x: x, y: y, width: 2, height: 2))
    }
}

struct Palette {
    var paper: UInt32
    var board: UInt32
    var tiles: [UInt32]       // used by the "board" variant: 2, 8, 128, 2048
    var hero: UInt32          // the 2048 tile
    var heroText: UInt32
    var ink: UInt32
    var inkText: UInt32
}

let light = Palette(paper: 0xF2EEE5, board: 0xE2DCCF, tiles: [0xCCDBBB, 0xF1E7B6, 0xD7867B, 0x76508F],
                    hero: 0x76508F, heroText: 0xF7F0FF, ink: 0x1E1D1B, inkText: 0xF2EEE5)
let dark = Palette(paper: 0x1E1D1B, board: 0x2E2C29, tiles: [0x434D3A, 0x565030, 0x76413C, 0x5F3F7D],
                   hero: 0x5F3F7D, heroText: 0xE7DAF8, ink: 0x0E0D0C, inkText: 0xE4DED2)
// Tinted icons are grayscale; iOS applies the user's tint on top.
let tinted = Palette(paper: 0x000000, board: 0x1A1A1A, tiles: [0x5A5A5A, 0x8A8A8A, 0xB8B8B8, 0xFFFFFF],
                     hero: 0xFFFFFF, heroText: 0x000000, ink: 0xFFFFFF, inkText: 0x000000)

func render(variant: String, palette p: Palette, grain: Bool, darkGrain: Bool) -> CGImage {
    let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.setFillColor(color(p.paper))
    ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
    if grain { drawGrain(in: ctx, dark: darkGrain) }

    switch variant {
    case "board":
        let boardSide: CGFloat = 640, origin = (size - boardSide) / 2
        let boardRect = CGRect(x: origin, y: origin, width: boardSide, height: boardSide)
        ctx.addPath(CGPath(roundedRect: boardRect, cornerWidth: 96, cornerHeight: 96, transform: nil))
        ctx.setFillColor(color(p.board)); ctx.fillPath()
        let gap: CGFloat = 36, cell = (boardSide - gap * 3) / 2
        // Top-left, top-right, bottom-left, bottom-right (CG origin is bottom-left).
        let cells = [CGPoint(x: 0, y: 1), CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0)]
        for (i, c) in cells.enumerated() {
            let r = CGRect(x: origin + gap + c.x * (cell + gap), y: origin + gap + c.y * (cell + gap), width: cell, height: cell)
            ctx.addPath(CGPath(roundedRect: r, cornerWidth: 56, cornerHeight: 56, transform: nil))
            ctx.setFillColor(color(p.tiles[i])); ctx.fillPath()
        }
    case "ink":
        let side: CGFloat = 620, o = (size - side) / 2
        ctx.addPath(CGPath(roundedRect: CGRect(x: o, y: o, width: side, height: side), cornerWidth: 120, cornerHeight: 120, transform: nil))
        ctx.setFillColor(color(p.ink)); ctx.fillPath()
        drawText("2048", in: ctx, center: CGPoint(x: size / 2, y: size / 2), font: roundedFont(size: 200, weight: .semibold), color: color(p.inkText))
    default: // "tile"
        let side: CGFloat = 620, o = (size - side) / 2
        ctx.addPath(CGPath(roundedRect: CGRect(x: o, y: o, width: side, height: side), cornerWidth: 120, cornerHeight: 120, transform: nil))
        ctx.setFillColor(color(p.hero)); ctx.fillPath()
        drawText("2048", in: ctx, center: CGPoint(x: size / 2, y: size / 2), font: roundedFont(size: 200, weight: .semibold), color: color(p.heroText))
    }
    return ctx.makeImage()!
}

func save(_ image: CGImage, to path: String) {
    let rep = NSBitmapImageRep(cgImage: image)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
let variant = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "tile"
save(render(variant: variant, palette: light, grain: true, darkGrain: false), to: "\(outDir)/AppIcon.png")
save(render(variant: variant, palette: dark, grain: true, darkGrain: true), to: "\(outDir)/AppIcon-Dark.png")
save(render(variant: variant, palette: tinted, grain: false, darkGrain: false), to: "\(outDir)/AppIcon-Tinted.png")
print("Wrote \(variant) icons to \(outDir)")
