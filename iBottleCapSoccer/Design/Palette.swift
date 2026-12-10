import SwiftUI
import UIKit

/// Colours come from the asset catalogue, each with a light and a dark variant.
enum Palette {
    static let background = Color("Background")
    static let card = Color("Card")
    static let cardStroke = Color("CardStroke")
    static let ink = Color("Ink")
    static let muted = Color("Muted")
    static let accent = Color("AccentColor")
    static let onAccent = Color("OnAccent")
    static let amber = Color("Amber")
    static let grass = Color("Grass")
    static let chalk = Color("Chalk")
    static let launch = Color("LaunchBackground")

    static func hex(_ value: UInt32) -> Color {
        Color(.sRGB,
              red: Double((value >> 16) & 0xFF) / 255,
              green: Double((value >> 8) & 0xFF) / 255,
              blue: Double(value & 0xFF) / 255)
    }

    static func uiHex(_ value: UInt32, alpha: CGFloat = 1) -> UIColor {
        UIColor(red: CGFloat((value >> 16) & 0xFF) / 255,
                green: CGFloat((value >> 8) & 0xFF) / 255,
                blue: CGFloat(value & 0xFF) / 255,
                alpha: alpha)
    }
}

extension Font {
    static func rounded(_ style: Font.TextStyle, weight: Font.Weight = .heavy) -> Font {
        .system(style, design: .rounded, weight: weight)
    }
}

extension Appearance {
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// Renders caps and the ball to images, cached by design and size.
@MainActor
enum CapImages {
    private static var cache: [String: UIImage] = [:]

    static func cap(_ design: CapDesign, size: CGFloat, light: CGPoint = CGPoint(x: -0.35, y: 0.4)) -> UIImage {
        let key = "\(design.id)-\(design.base)-\(Int(size))-\(Int(light.x * 20))-\(Int(light.y * 20))"
        if let image = cache[key] { return image }
        let image = UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { r in
            let ctx = r.cgContext
            ctx.translateBy(x: 0, y: size)
            ctx.scaleBy(x: 1, y: -1)
            CapArt.drawCap(design, in: ctx, rect: CGRect(x: 0, y: 0, width: size, height: size), light: light)
        }
        if cache.count > 400 { cache.removeAll() }
        cache[key] = image
        return image
    }

    static func ball(size: CGFloat) -> UIImage {
        let key = "ball-\(Int(size))"
        if let image = cache[key] { return image }
        let image = UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { r in
            let ctx = r.cgContext
            ctx.translateBy(x: 0, y: size)
            ctx.scaleBy(x: 1, y: -1)
            CapArt.drawBall(in: ctx, rect: CGRect(x: 0, y: 0, width: size, height: size))
        }
        cache[key] = image
        return image
    }
}

/// A cap drawn in SwiftUI from the shared artwork.
struct CapView: View {
    let design: CapDesign
    var size: CGFloat = 56
    var locked = false

    var body: some View {
        Image(uiImage: CapImages.cap(design, size: size * 2))
            .resizable()
            .frame(width: size, height: size)
            .saturation(locked ? 0 : 1)
            .opacity(locked ? 0.35 : 1)
            .shadow(color: .black.opacity(locked ? 0 : 0.3), radius: size * 0.06, x: size * 0.03, y: size * 0.06)
            .accessibilityHidden(true)
    }
}
