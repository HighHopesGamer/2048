// Generates the 1024×1024 app icon PNGs (light, dark, tinted) from the game's palette.
// Usage: swift tools/IconGenerator.swift <output-dir> [variant]
// Variants: paper (default), tile, board, ink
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
    var card: UInt32 = 0xFAF7F0      // "paper" variant: the sheet of paper
    var cardInk: UInt32 = 0x6A4A82   // "paper" variant: printed number
    var fibers: Bool = true          // "paper" variant: visible paper fibers
}

let light = Palette(paper: 0xF2EEE5, board: 0xE2DCCF, tiles: [0xCCDBBB, 0xF1E7B6, 0xD7867B, 0x76508F],
                    hero: 0x76508F, heroText: 0xF7F0FF, ink: 0x1E1D1B, inkText: 0xF2EEE5)
let dark = Palette(paper: 0x1E1D1B, board: 0x2E2C29, tiles: [0x434D3A, 0x565030, 0x76413C, 0x5F3F7D],
                   hero: 0x5F3F7D, heroText: 0xE7DAF8, ink: 0x0E0D0C, inkText: 0xE4DED2,
                   card: 0x2F2D29, cardInk: 0xC3A8DE)
// Tinted icons are grayscale; iOS applies the user's tint on top.
let tinted = Palette(paper: 0x000000, board: 0x1A1A1A, tiles: [0x5A5A5A, 0x8A8A8A, 0xB8B8B8, 0xFFFFFF],
                     hero: 0xFFFFFF, heroText: 0x000000, ink: 0xFFFFFF, inkText: 0x000000,
                     card: 0x2A2A2A, cardInk: 0xFFFFFF, fibers: false)


/// Deterministic random numbers so the icon is reproducible.
struct IconRNG {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    mutating func unit() -> CGFloat { CGFloat(next() % 10_000) / 10_000 }
}

/// Paper texture: soft mottling, short fibers and fine grain, clipped to `rect`.
func drawPaperTexture(in ctx: CGContext, rect: CGRect, dark: Bool, seed: UInt64, strength: CGFloat, mottling: CGFloat = 1) {
    var rng = IconRNG(state: seed)
    let tone: CGFloat = dark ? 1 : 0
    // Large, very soft blotches (uneven pulp density).
    for _ in 0..<70 {
        let r = 60 + rng.unit() * 160
        let c = CGPoint(x: rect.minX + rng.unit() * rect.width, y: rect.minY + rng.unit() * rect.height)
        let a = (0.012 + rng.unit() * 0.018) * strength * mottling
        let colors = [CGColor(gray: tone, alpha: a), CGColor(gray: tone, alpha: 0)] as CFArray
        let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceGray(), colors: colors, locations: [0, 1])!
        ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: r, options: [])
    }
    // Fibers: short, slightly curved strokes in light and dark.
    ctx.setLineCap(.round)
    for i in 0..<1_400 {
        let start = CGPoint(x: rect.minX + rng.unit() * rect.width, y: rect.minY + rng.unit() * rect.height)
        let angle = rng.unit() * .pi * 2
        let length = 10 + rng.unit() * 34
        let bend = (rng.unit() - 0.5) * 10
        let end = CGPoint(x: start.x + cos(angle) * length, y: start.y + sin(angle) * length)
        let control = CGPoint(x: (start.x + end.x) / 2 - sin(angle) * bend, y: (start.y + end.y) / 2 + cos(angle) * bend)
        let light = i % 3 == 0
        let a = (0.03 + rng.unit() * 0.05) * strength
        ctx.setStrokeColor(light ? CGColor(gray: dark ? 0 : 1, alpha: a * 1.6) : CGColor(gray: tone, alpha: a))
        ctx.setLineWidth(0.8 + rng.unit() * 1.2)
        ctx.beginPath(); ctx.move(to: start); ctx.addQuadCurve(to: end, control: control); ctx.strokePath()
    }
    // Fine grain.
    for _ in 0..<40_000 {
        let x = rect.minX + rng.unit() * rect.width, y = rect.minY + rng.unit() * rect.height
        ctx.setFillColor(CGColor(gray: tone, alpha: rng.unit() * 0.05 * strength))
        ctx.fill(CGRect(x: x, y: y, width: 1.5, height: 1.5))
    }
}

/// A sheet of paper with a soft shadow and "2048" printed in ink.
func drawPaperCard(in ctx: CGContext, palette p: Palette, dark: Bool) {
    let side: CGFloat = 640, o = (size - side) / 2
    let rect = CGRect(x: o, y: o, width: side, height: side)
    let path = CGPath(roundedRect: rect, cornerWidth: 64, cornerHeight: 64, transform: nil)

    // Soft shadow lifting the sheet off the background.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 46, color: CGColor(gray: 0, alpha: dark ? 0.55 : 0.20))
    ctx.addPath(path); ctx.setFillColor(color(p.card)); ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(path); ctx.clip()
    if p.fibers { drawPaperTexture(in: ctx, rect: rect, dark: dark, seed: 77, strength: 0.75, mottling: 0.3) }
    // Faint light along the top edge, as on a slightly curled sheet (not on the tinted icon).
    if p.fibers {
    let edge = CGGradient(colorsSpace: CGColorSpaceCreateDeviceGray(),
                          colors: [CGColor(gray: 1, alpha: dark ? 0.05 : 0.35), CGColor(gray: 1, alpha: 0)] as CFArray,
                          locations: [0, 1])!
    ctx.drawLinearGradient(edge, start: CGPoint(x: 0, y: rect.maxY), end: CGPoint(x: 0, y: rect.maxY - 120), options: [])
    }
    ctx.restoreGState()

    // Printed number: ink with tiny gaps, like letterpress on fibrous paper.
    let font = roundedFont(size: 210, weight: .semibold)
    let center = CGPoint(x: size / 2, y: size / 2)
    if p.fibers {
        // Slight ink spread under the letters.
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 3, color: color(p.cardInk, alpha: 0.35))
        drawText("2048", in: ctx, center: center, font: font, color: color(p.cardInk))
        ctx.restoreGState()
        // Speckles of paper showing through the ink.
        ctx.saveGState()
        ctx.setBlendMode(.normal)
        var rng = IconRNG(state: 9)
        let textBox = CGRect(x: o + 60, y: center.y - 130, width: side - 120, height: 260)
        for _ in 0..<1_800 {
            let x = textBox.minX + rng.unit() * textBox.width, y = textBox.minY + rng.unit() * textBox.height
            ctx.setFillColor(color(p.card, alpha: 0.10 + rng.unit() * 0.25))
            ctx.fill(CGRect(x: x, y: y, width: 1.5, height: 1.5))
        }
        ctx.restoreGState()
    } else {
        drawText("2048", in: ctx, center: center, font: font, color: color(p.cardInk))
    }
}

func render(variant: String, palette p: Palette, grain: Bool, darkGrain: Bool) -> CGImage {
    let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    // The paper variant sits on a slightly deeper, warmer paper so the sheet stands out.
    let background = variant == "paper" && grain && !darkGrain ? 0xEAE3D5 : p.paper
    ctx.setFillColor(color(background))
    ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
    if grain {
        if variant == "paper" {
            drawPaperTexture(in: ctx, rect: CGRect(x: 0, y: 0, width: size, height: size), dark: darkGrain, seed: 2048, strength: 0.8)
        } else {
            drawGrain(in: ctx, dark: darkGrain)
        }
    }

    switch variant {
    case "paper":
        drawPaperCard(in: ctx, palette: p, dark: darkGrain)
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
let variant = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "paper"
save(render(variant: variant, palette: light, grain: true, darkGrain: false), to: "\(outDir)/AppIcon.png")
save(render(variant: variant, palette: dark, grain: true, darkGrain: true), to: "\(outDir)/AppIcon-Dark.png")
save(render(variant: variant, palette: tinted, grain: false, darkGrain: false), to: "\(outDir)/AppIcon-Tinted.png")
print("Wrote \(variant) icons to \(outDir)")
