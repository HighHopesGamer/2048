import SwiftUI
import UIKit

/// Matte paper background with a subtle, tiled grain.
struct PaperBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            Theme.paper
            Image(uiImage: PaperGrain.image)
                .resizable(resizingMode: .tile)
                .blendMode(colorScheme == .dark ? .screen : .multiply)
                .opacity(colorScheme == .dark ? 0.035 : 0.10)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Generates a grayscale noise tile once; deterministic so the paper looks the same every launch.
enum PaperGrain {
    static let image: UIImage = makeImage(size: 192)

    private static func makeImage(size: Int) -> UIImage {
        var generator = SeededGenerator(seed: 2048)
        var pixels = [UInt8](repeating: 0, count: size * size)
        for i in pixels.indices {
            // Mostly light speckles with occasional darker fibers.
            let base = UInt8.random(in: 150...255, using: &generator)
            pixels[i] = Int.random(in: 0..<40, using: &generator) == 0 ? base / 2 : base
        }
        let provider = CGDataProvider(data: Data(pixels) as CFData)!
        let cgImage = CGImage(
            width: size,
            height: size,
            bitsPerComponent: 8,
            bitsPerPixel: 8,
            bytesPerRow: size,
            space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )!
        return UIImage(cgImage: cgImage, scale: 2, orientation: .up)
    }
}
