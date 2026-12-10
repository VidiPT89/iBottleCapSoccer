import CoreGraphics
import CoreText
import Foundation

/// Draws caps and the ball with Core Graphics only, so the same code paints the pitch,
/// the collection and the app icon.
enum CapArt {
    static let teeth = 21

    static func color(_ hex: UInt32, alpha: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: alpha)
    }

    static func shade(_ hex: UInt32, _ amount: CGFloat) -> CGColor {
        let r = CGFloat((hex >> 16) & 0xFF) / 255, g = CGFloat((hex >> 8) & 0xFF) / 255, b = CGFloat(hex & 0xFF) / 255
        func mix(_ c: CGFloat) -> CGFloat { amount >= 0 ? c + (1 - c) * amount : c * (1 + amount) }
        return CGColor(srgbRed: mix(r), green: mix(g), blue: mix(b), alpha: 1)
    }

    /// The crimped crown outline seen from above.
    static func crownPath(center c: CGPoint, radius r: CGFloat) -> CGPath {
        let path = CGMutablePath()
        let steps = teeth * 8
        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps) * 2 * .pi
            let wave = cos(CGFloat(teeth) * t)
            let rr = r * (0.935 + 0.065 * wave)
            let p = CGPoint(x: c.x + rr * cos(t), y: c.y + rr * sin(t))
            i == 0 ? path.move(to: p) : path.addLine(to: p)
        }
        path.closeSubpath()
        return path
    }

    /// Draws a full cap filling `rect`. `light` is the highlight direction in unit coordinates
    /// (-1...1), which lets the collection move the shine with the device tilt.
    static func drawCap(_ design: CapDesign, in ctx: CGContext, rect: CGRect, light: CGPoint = CGPoint(x: -0.35, y: 0.4)) {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        let golden = design.isGolden
        let metalHi: UInt32 = golden ? 0xFFF1B8 : 0xF4F4F2
        let metalMid: UInt32 = golden ? 0xD9A61E : 0xB9BCC2
        let metalLo: UInt32 = golden ? 0x7A5208 : 0x5C6068

        ctx.saveGState()
        // Crown with metallic gradient.
        let crown = crownPath(center: c, radius: r)
        ctx.addPath(crown)
        ctx.clip()
        let lightPoint = CGPoint(x: c.x + light.x * r * 0.8, y: c.y + light.y * r * 0.8)
        if let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                              colors: [color(metalHi), color(metalMid), color(metalLo)] as CFArray,
                              locations: [0, 0.55, 1]) {
            ctx.drawRadialGradient(g, startCenter: lightPoint, startRadius: 0, endCenter: c, endRadius: r * 1.15,
                                   options: [.drawsAfterEndLocation])
        }
        // Fine crimp lines between the teeth.
        ctx.setStrokeColor(color(metalLo, alpha: 0.45))
        ctx.setLineWidth(max(0.5, r * 0.018))
        for i in 0..<teeth {
            let t = (CGFloat(i) + 0.5) / CGFloat(teeth) * 2 * .pi
            ctx.move(to: CGPoint(x: c.x + r * 0.8 * cos(t), y: c.y + r * 0.8 * sin(t)))
            ctx.addLine(to: CGPoint(x: c.x + r * cos(t), y: c.y + r * sin(t)))
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Inner rim ring.
        let rim = r * 0.8
        ctx.setFillColor(color(metalLo, alpha: 0.55))
        ctx.fillEllipse(in: CGRect(x: c.x - rim, y: c.y - rim, width: rim * 2, height: rim * 2))

        // Painted top.
        let top = r * 0.74
        let topRect = CGRect(x: c.x - top, y: c.y - top, width: top * 2, height: top * 2)
        ctx.saveGState()
        ctx.addEllipse(in: topRect)
        ctx.clip()
        if let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                              colors: [shade(design.base, 0.18), color(design.base), shade(design.base, -0.28)] as CFArray,
                              locations: [0, 0.6, 1]) {
            ctx.drawRadialGradient(g, startCenter: lightPoint, startRadius: 0, endCenter: c, endRadius: top * 1.2,
                                   options: [.drawsAfterEndLocation])
        }
        drawMotif(design.motif, ink: design.ink, base: design.base, ctx: ctx, center: c, radius: top * 0.78)
        ctx.restoreGState()

        // Specular highlight.
        ctx.saveGState()
        ctx.addPath(crown)
        ctx.clip()
        if let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                              colors: [CGColor(gray: 1, alpha: 0.55), CGColor(gray: 1, alpha: 0)] as CFArray,
                              locations: [0, 1]) {
            ctx.drawRadialGradient(g, startCenter: lightPoint, startRadius: 0, endCenter: lightPoint, endRadius: r * 0.75,
                                   options: [])
        }
        ctx.restoreGState()
    }

    /// The ball: white leather with black patches, lit from the top left.
    static func drawBall(in ctx: CGContext, rect: CGRect) {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
        ctx.clip()
        ctx.setFillColor(CGColor(gray: 0.97, alpha: 1))
        ctx.fill(rect)
        ctx.setFillColor(CGColor(gray: 0.1, alpha: 1))
        ctx.addPath(polygon(center: c, radius: r * 0.36, sides: 5, rotation: .pi / 2))
        ctx.fillPath()
        for i in 0..<5 {
            let a = CGFloat(i) / 5 * 2 * .pi + .pi / 2 + .pi / 5
            let p = CGPoint(x: c.x + cos(a) * r * 0.98, y: c.y + sin(a) * r * 0.98)
            ctx.addPath(polygon(center: p, radius: r * 0.34, sides: 5, rotation: a + .pi))
            ctx.fillPath()
        }
        ctx.setStrokeColor(CGColor(gray: 0.45, alpha: 0.7))
        ctx.setLineWidth(max(0.4, r * 0.05))
        for i in 0..<5 {
            let a = CGFloat(i) / 5 * 2 * .pi + .pi / 2
            ctx.move(to: CGPoint(x: c.x + cos(a) * r * 0.36, y: c.y + sin(a) * r * 0.36))
            ctx.addLine(to: CGPoint(x: c.x + cos(a) * r * 0.7, y: c.y + sin(a) * r * 0.7))
        }
        ctx.strokePath()
        if let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                              colors: [CGColor(gray: 1, alpha: 0.5), CGColor(gray: 1, alpha: 0), CGColor(gray: 0, alpha: 0.35)] as CFArray,
                              locations: [0, 0.5, 1]) {
            let lp = CGPoint(x: c.x - r * 0.35, y: c.y + r * 0.4)
            ctx.drawRadialGradient(g, startCenter: lp, startRadius: 0, endCenter: c, endRadius: r * 1.05, options: [])
        }
        ctx.restoreGState()
    }

    // MARK: Motifs

    private static func polygon(center c: CGPoint, radius r: CGFloat, sides: Int, rotation: CGFloat) -> CGPath {
        let path = CGMutablePath()
        for i in 0..<sides {
            let a = rotation + CGFloat(i) / CGFloat(sides) * 2 * .pi
            let p = CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
            i == 0 ? path.move(to: p) : path.addLine(to: p)
        }
        path.closeSubpath()
        return path
    }

    private static func starPath(center c: CGPoint, outer: CGFloat, inner: CGFloat, points: Int = 5, rotation: CGFloat = .pi / 2) -> CGPath {
        let path = CGMutablePath()
        for i in 0..<(points * 2) {
            let rr = i.isMultiple(of: 2) ? outer : inner
            let a = rotation + CGFloat(i) / CGFloat(points * 2) * 2 * .pi
            let p = CGPoint(x: c.x + rr * cos(a), y: c.y + rr * sin(a))
            i == 0 ? path.move(to: p) : path.addLine(to: p)
        }
        path.closeSubpath()
        return path
    }

    static func drawMotif(_ motif: CapMotif, ink: UInt32, base: UInt32, ctx: CGContext, center c: CGPoint, radius s: CGFloat) {
        // Motif space: unit square centred on the cap, y up.
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: c.x + x * s, y: c.y + y * s) }
        func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
            CGRect(x: c.x + x * s, y: c.y + y * s, width: w * s, height: h * s)
        }
        let inkColor = color(ink)
        let baseColor = color(base)
        ctx.setFillColor(inkColor)
        ctx.setStrokeColor(inkColor)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        switch motif {
        case .star:
            ctx.addPath(starPath(center: c, outer: s * 0.95, inner: s * 0.4))
            ctx.fillPath()
        case .stripes:
            for x in [-0.75, -0.15, 0.45] as [CGFloat] {
                ctx.fill(rect(x, -1.4, 0.3, 2.8))
            }
        case .sun:
            ctx.fillEllipse(in: rect(-0.42, -0.42, 0.84, 0.84))
            for i in 0..<12 {
                let a = CGFloat(i) / 12 * 2 * .pi
                let path = CGMutablePath()
                path.move(to: p(cos(a - 0.12) * 0.55, sin(a - 0.12) * 0.55))
                path.addLine(to: p(cos(a) * 0.98, sin(a) * 0.98))
                path.addLine(to: p(cos(a + 0.12) * 0.55, sin(a + 0.12) * 0.55))
                path.closeSubpath()
                ctx.addPath(path)
            }
            ctx.fillPath()
        case .anchor:
            ctx.setLineWidth(s * 0.16)
            ctx.strokeEllipse(in: rect(-0.16, 0.56, 0.32, 0.32))
            ctx.move(to: p(0, 0.56)); ctx.addLine(to: p(0, -0.8))
            ctx.move(to: p(-0.42, 0.3)); ctx.addLine(to: p(0.42, 0.3))
            ctx.strokePath()
            ctx.addArc(center: p(0, -0.2), radius: s * 0.62, startAngle: .pi * 1.05, endAngle: .pi * 1.95, clockwise: false)
            ctx.strokePath()
            for sx in [-1.0, 1.0] as [CGFloat] {
                let tip = CGMutablePath()
                tip.move(to: p(sx * 0.72, -0.05)); tip.addLine(to: p(sx * 0.48, -0.12)); tip.addLine(to: p(sx * 0.66, -0.34))
                tip.closeSubpath()
                ctx.addPath(tip)
            }
            ctx.fillPath()
        case .number10:
            drawText("10", ctx: ctx, center: c, size: s * 1.15, color: inkColor)
        case .heart:
            let path = CGMutablePath()
            path.move(to: p(0, -0.85))
            path.addCurve(to: p(-0.95, 0.25), control1: p(-0.4, -0.45), control2: p(-0.95, -0.25))
            path.addArc(center: p(-0.48, 0.3), radius: s * 0.48, startAngle: .pi, endAngle: 0, clockwise: true)
            path.addArc(center: p(0.48, 0.3), radius: s * 0.48, startAngle: .pi, endAngle: 0, clockwise: true)
            path.addCurve(to: p(0, -0.85), control1: p(0.95, -0.25), control2: p(0.4, -0.45))
            ctx.addPath(path)
            ctx.fillPath()
        case .wave:
            ctx.setLineWidth(s * 0.17)
            for y in [-0.5, 0, 0.5] as [CGFloat] {
                ctx.move(to: p(-1, y))
                ctx.addCurve(to: p(0, y), control1: p(-0.75, y + 0.35), control2: p(-0.25, y + 0.35))
                ctx.addCurve(to: p(1, y), control1: p(0.25, y - 0.35), control2: p(0.75, y - 0.35))
            }
            ctx.strokePath()
        case .flower:
            for i in 0..<6 {
                let a = CGFloat(i) / 6 * 2 * .pi
                ctx.fillEllipse(in: rect(cos(a) * 0.5 - 0.3, sin(a) * 0.5 - 0.3, 0.6, 0.6))
            }
            ctx.setFillColor(baseColor)
            ctx.fillEllipse(in: rect(-0.26, -0.26, 0.52, 0.52))
        case .checker:
            let n = 5
            let cell = 2.4 / CGFloat(n)
            for i in 0..<n {
                for j in 0..<n where (i + j).isMultiple(of: 2) {
                    ctx.fill(rect(-1.2 + CGFloat(i) * cell, -1.2 + CGFloat(j) * cell, cell, cell))
                }
            }
        case .moon:
            let path = CGMutablePath()
            path.addEllipse(in: rect(-0.8, -0.8, 1.6, 1.6))
            path.addEllipse(in: rect(-0.35, -0.55, 1.4, 1.4))
            ctx.addPath(path)
            ctx.fillPath(using: .evenOdd)
            ctx.addPath(starPath(center: p(0.45, 0.45), outer: s * 0.18, inner: s * 0.08))
            ctx.fillPath()
        case .pine:
            for (y, w) in [(0.35, 0.5), (-0.05, 0.7), (-0.45, 0.9)] as [(CGFloat, CGFloat)] {
                let tri = CGMutablePath()
                tri.move(to: p(0, y + 0.6)); tri.addLine(to: p(-w, y - 0.15)); tri.addLine(to: p(w, y - 0.15))
                tri.closeSubpath()
                ctx.addPath(tri)
            }
            ctx.fillPath()
            ctx.fill(rect(-0.12, -0.9, 0.24, 0.3))
        case .clover:
            for a in [CGFloat.pi / 2, .pi * 7 / 6, .pi * 11 / 6] {
                ctx.fillEllipse(in: rect(cos(a) * 0.4 - 0.36, sin(a) * 0.4 - 0.36 + 0.1, 0.72, 0.72))
            }
            ctx.setLineWidth(s * 0.14)
            ctx.move(to: p(0, 0)); ctx.addQuadCurve(to: p(0.25, -0.9), control: p(0.05, -0.6))
            ctx.strokePath()
        case .rooster:
            ctx.fillEllipse(in: rect(-0.55, -0.45, 0.95, 0.75))
            ctx.fillEllipse(in: rect(0.12, 0.05, 0.42, 0.42))
            for (x, y) in [(0.2, 0.45), (0.33, 0.52), (0.46, 0.45)] as [(CGFloat, CGFloat)] {
                ctx.fillEllipse(in: rect(x - 0.08, y - 0.04, 0.16, 0.16))
            }
            let beak = CGMutablePath()
            beak.move(to: p(0.52, 0.3)); beak.addLine(to: p(0.75, 0.22)); beak.addLine(to: p(0.52, 0.14))
            beak.closeSubpath()
            ctx.addPath(beak)
            ctx.fillPath()
            ctx.setLineWidth(s * 0.13)
            for (dx, dy) in [(-0.95, 0.55), (-0.85, 0.75), (-1.0, 0.25)] as [(CGFloat, CGFloat)] {
                ctx.move(to: p(-0.45, 0)); ctx.addQuadCurve(to: p(dx, dy), control: p(-0.75, -0.1))
            }
            ctx.move(to: p(-0.15, -0.4)); ctx.addLine(to: p(-0.2, -0.8))
            ctx.move(to: p(0.1, -0.4)); ctx.addLine(to: p(0.12, -0.8))
            ctx.strokePath()
            ctx.setFillColor(baseColor)
            ctx.fillEllipse(in: rect(0.33, 0.22, 0.09, 0.09))
        case .lightning:
            let bolt = CGMutablePath()
            bolt.move(to: p(0.2, 1)); bolt.addLine(to: p(-0.5, -0.05)); bolt.addLine(to: p(-0.02, -0.05))
            bolt.addLine(to: p(-0.25, -1)); bolt.addLine(to: p(0.55, 0.15)); bolt.addLine(to: p(0.06, 0.15))
            bolt.closeSubpath()
            ctx.addPath(bolt)
            ctx.fillPath()
        case .crown:
            let crown = CGMutablePath()
            crown.move(to: p(-0.8, -0.45)); crown.addLine(to: p(-0.9, 0.45)); crown.addLine(to: p(-0.45, 0.05))
            crown.addLine(to: p(0, 0.65)); crown.addLine(to: p(0.45, 0.05)); crown.addLine(to: p(0.9, 0.45))
            crown.addLine(to: p(0.8, -0.45))
            crown.closeSubpath()
            ctx.addPath(crown)
            ctx.fillPath()
            ctx.fill(rect(-0.8, -0.7, 1.6, 0.18))
            ctx.setFillColor(baseColor)
            for x in [-0.45, 0, 0.45] as [CGFloat] { ctx.fillEllipse(in: rect(x - 0.09, -0.3, 0.18, 0.18)) }
        case .fish:
            ctx.fillEllipse(in: rect(-0.7, -0.38, 1.25, 0.76))
            let tail = CGMutablePath()
            tail.move(to: p(-0.55, 0)); tail.addLine(to: p(-1, 0.42)); tail.addLine(to: p(-1, -0.42))
            tail.closeSubpath()
            ctx.addPath(tail)
            ctx.fillPath()
            ctx.setFillColor(baseColor)
            ctx.fillEllipse(in: rect(0.22, 0.04, 0.13, 0.13))
            ctx.setStrokeColor(baseColor)
            ctx.setLineWidth(s * 0.06)
            ctx.addArc(center: p(0.05, 0), radius: s * 0.3, startAngle: -0.9, endAngle: 0.9, clockwise: false)
            ctx.strokePath()
        case .swallow:
            let bird = CGMutablePath()
            bird.move(to: p(0.85, 0.15))
            bird.addQuadCurve(to: p(0.1, 0.12), control: p(0.5, 0.35))
            bird.addQuadCurve(to: p(-0.75, 0.75), control: p(-0.3, 0.6))
            bird.addQuadCurve(to: p(-0.15, -0.05), control: p(-0.3, 0.2))
            bird.addLine(to: p(-0.95, -0.55))
            bird.addLine(to: p(-0.35, -0.3))
            bird.addLine(to: p(-0.6, -0.85))
            bird.addQuadCurve(to: p(0.85, 0.15), control: p(0.3, -0.25))
            bird.closeSubpath()
            ctx.addPath(bird)
            ctx.fillPath()
        case .key:
            ctx.setLineWidth(s * 0.16)
            ctx.strokeEllipse(in: rect(-0.85, -0.3, 0.6, 0.6))
            ctx.move(to: p(-0.25, 0)); ctx.addLine(to: p(0.9, 0))
            ctx.move(to: p(0.55, 0)); ctx.addLine(to: p(0.55, -0.32))
            ctx.move(to: p(0.8, 0)); ctx.addLine(to: p(0.8, -0.25))
            ctx.strokePath()
        case .bell:
            let bell = CGMutablePath()
            bell.move(to: p(-0.75, -0.45))
            bell.addQuadCurve(to: p(-0.5, 0.2), control: p(-0.5, -0.3))
            bell.addQuadCurve(to: p(0.5, 0.2), control: p(0, 1.05))
            bell.addQuadCurve(to: p(0.75, -0.45), control: p(0.5, -0.3))
            bell.closeSubpath()
            ctx.addPath(bell)
            ctx.fillPath()
            ctx.fillEllipse(in: rect(-0.14, -0.72, 0.28, 0.28))
            ctx.fill(rect(-0.08, 0.6, 0.16, 0.22))
        case .sailboat:
            let big = CGMutablePath()
            big.move(to: p(0.05, 0.9)); big.addLine(to: p(0.05, -0.25)); big.addLine(to: p(0.75, -0.25))
            big.closeSubpath()
            let small = CGMutablePath()
            small.move(to: p(-0.05, 0.7)); small.addLine(to: p(-0.05, -0.25)); small.addLine(to: p(-0.6, -0.25))
            small.closeSubpath()
            let hull = CGMutablePath()
            hull.move(to: p(-0.85, -0.38)); hull.addLine(to: p(0.85, -0.38)); hull.addLine(to: p(0.55, -0.7))
            hull.addLine(to: p(-0.55, -0.7))
            hull.closeSubpath()
            ctx.addPath(big); ctx.addPath(small); ctx.addPath(hull)
            ctx.fillPath()
        case .trophy:
            let cup = CGMutablePath()
            cup.move(to: p(-0.55, 0.75)); cup.addLine(to: p(0.55, 0.75))
            cup.addQuadCurve(to: p(0, -0.15), control: p(0.55, 0))
            cup.addQuadCurve(to: p(-0.55, 0.75), control: p(-0.55, 0))
            ctx.addPath(cup)
            ctx.fillPath()
            ctx.setLineWidth(s * 0.12)
            ctx.addArc(center: p(-0.55, 0.42), radius: s * 0.25, startAngle: .pi / 2, endAngle: .pi * 1.5, clockwise: false)
            ctx.strokePath()
            ctx.addArc(center: p(0.55, 0.42), radius: s * 0.25, startAngle: .pi / 2, endAngle: -.pi / 2, clockwise: true)
            ctx.strokePath()
            ctx.fill(rect(-0.09, -0.5, 0.18, 0.4))
            ctx.fill(rect(-0.42, -0.75, 0.84, 0.25))
        case .diamond:
            let gem = CGMutablePath()
            gem.move(to: p(-0.85, 0.3)); gem.addLine(to: p(-0.45, 0.75)); gem.addLine(to: p(0.45, 0.75))
            gem.addLine(to: p(0.85, 0.3)); gem.addLine(to: p(0, -0.85))
            gem.closeSubpath()
            ctx.addPath(gem)
            ctx.fillPath()
            ctx.setStrokeColor(baseColor)
            ctx.setLineWidth(s * 0.06)
            ctx.move(to: p(-0.85, 0.3)); ctx.addLine(to: p(0.85, 0.3))
            ctx.move(to: p(-0.3, 0.3)); ctx.addLine(to: p(0, -0.85)); ctx.addLine(to: p(0.3, 0.3))
            ctx.move(to: p(-0.45, 0.75)); ctx.addLine(to: p(-0.3, 0.3))
            ctx.move(to: p(0.45, 0.75)); ctx.addLine(to: p(0.3, 0.3))
            ctx.strokePath()
        case .gull:
            ctx.setLineWidth(s * 0.2)
            ctx.move(to: p(-0.95, 0.1))
            ctx.addQuadCurve(to: p(0, 0.05), control: p(-0.5, 0.75))
            ctx.addQuadCurve(to: p(0.95, 0.1), control: p(0.5, 0.75))
            ctx.strokePath()
            ctx.setLineWidth(s * 0.1)
            ctx.move(to: p(-0.6, -0.5)); ctx.addQuadCurve(to: p(0.6, -0.5), control: p(0, -0.3))
            ctx.strokePath()
        case .comet:
            ctx.addPath(starPath(center: p(0.35, 0.35), outer: s * 0.5, inner: s * 0.22))
            ctx.fillPath()
            for (i, w) in [(0, 0.16), (1, 0.11), (2, 0.07)] as [(Int, CGFloat)] {
                ctx.setLineWidth(s * w)
                let off = CGFloat(i - 1) * 0.28
                ctx.move(to: p(0.05 + off * 0.7, 0.05 - off * 0.7))
                ctx.addLine(to: p(-0.85 + off * 0.7, -0.85 - off * 0.7))
                ctx.strokePath()
            }
        }
    }

    private static func drawText(_ text: String, ctx: CGContext, center c: CGPoint, size: CGFloat, color: CGColor) {
        let font = CTFontCreateWithName("Avenir Next Condensed Heavy" as CFString, size, nil)
        let attrs: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
        ]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attrs))
        let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        ctx.saveGState()
        ctx.textMatrix = .identity
        ctx.textPosition = CGPoint(x: c.x - bounds.midX, y: c.y - bounds.midY)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }
}
