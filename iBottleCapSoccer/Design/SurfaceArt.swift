import UIKit

/// Maps pitch units to scene points. Scene coordinates have y pointing up, like the engine.
struct PitchLayout: Equatable {
    var center: CGPoint
    var scale: CGFloat

    static let frameWidth = 66.0
    static let frameHeight = 112.0

    static func fit(in rect: CGRect) -> PitchLayout {
        let s = min(rect.width / frameWidth, rect.height / frameHeight)
        return PitchLayout(center: CGPoint(x: rect.midX, y: rect.midY), scale: max(1, s))
    }

    func point(_ v: Vec2) -> CGPoint {
        CGPoint(x: center.x + CGFloat(v.x) * scale, y: center.y + CGFloat(v.y) * scale)
    }

    func vec(_ p: CGPoint) -> Vec2 {
        Vec2(Double((p.x - center.x) / scale), Double((p.y - center.y) / scale))
    }

    func length(_ units: Double) -> CGFloat { CGFloat(units) * scale }
}

/// Paints the floor, the markings and the boards into one image for the pitch background.
enum SurfaceArt {
    static func image(surface: Surface, dark: Bool, size: CGSize, layout: PitchLayout) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = min(UIScreen.main.scale, 2)
        return UIGraphicsImageRenderer(size: size, format: format).image { r in
            let ctx = r.cgContext
            ctx.translateBy(x: 0, y: size.height)
            ctx.scaleBy(x: 1, y: -1)
            var rng = SeededRandom(seed: UInt64(Surface.allCases.firstIndex(of: surface) ?? 0) &+ 17)
            let full = CGRect(origin: .zero, size: size)
            paintFloor(surface, ctx: ctx, rect: full, layout: layout, rng: &rng)
            paintGoalFloors(surface, ctx: ctx, layout: layout)
            paintMarkings(surface, ctx: ctx, layout: layout, rng: &rng)
            paintBoards(surface, ctx: ctx, layout: layout)
            if dark {
                ctx.setFillColor(UIColor(white: 0, alpha: 0.38).cgColor)
                ctx.fill(full)
            }
            vignette(ctx: ctx, rect: full, strength: dark ? 0.5 : 0.28)
        }
    }

    // MARK: Floors

    private static func paintFloor(_ surface: Surface, ctx: CGContext, rect: CGRect, layout: PitchLayout, rng: inout SeededRandom) {
        switch surface {
        case .grass: grass(ctx, rect, layout, &rng)
        case .schoolyard: concrete(ctx, rect, layout, &rng)
        case .schoolDesk: wood(ctx, rect, layout, &rng)
        case .cafeTable: marble(ctx, rect, layout, &rng)
        case .kitchenTable: oilcloth(ctx, rect, layout, &rng)
        }
    }

    /// A well-kept pitch: mowing stripes across the field, darker grass round it and a few tufts.
    private static func grass(_ ctx: CGContext, _ rect: CGRect, _ layout: PitchLayout, _ rng: inout SeededRandom) {
        ctx.setFillColor(Palette.uiHex(0x2E6B34).cgColor)
        ctx.fill(rect)
        // Stripes run the width of the pitch and carry on past the boards, as on a real ground.
        let band = layout.length(Arena.halfLength * 2 / 12)
        var y = layout.center.y - band * 6
        while y > rect.minY { y -= band * 2 }
        var light = false
        while y < rect.maxY {
            ctx.setFillColor(Palette.uiHex(light ? 0x3F8A44 : 0x34783A).cgColor)
            ctx.fill(CGRect(x: rect.minX, y: y, width: rect.width, height: band))
            y += band
            light.toggle()
        }
        // Blades of grass: short strokes in lighter and darker greens.
        let blades = Int(rect.width * rect.height / 14)
        for _ in 0..<blades {
            let x = rng.range(0, Double(rect.width)), by = rng.range(0, Double(rect.height))
            let tall = rng.range(1.2, 3.2)
            let lean = rng.range(-0.8, 0.8)
            let lighter = rng.unit() < 0.5
            ctx.setStrokeColor((lighter ? UIColor(red: 0.62, green: 0.85, blue: 0.45, alpha: CGFloat(rng.range(0.05, 0.16)))
                                        : UIColor(red: 0.05, green: 0.2, blue: 0.06, alpha: CGFloat(rng.range(0.06, 0.18)))).cgColor)
            ctx.setLineWidth(CGFloat(rng.range(0.5, 1.0)))
            ctx.move(to: CGPoint(x: x, y: by))
            ctx.addLine(to: CGPoint(x: x + lean, y: by + tall))
            ctx.strokePath()
        }
        // The ground outside the boards is in shade.
        let w = layout.length(Arena.halfWidth), l = layout.length(Arena.halfLength)
        let field = CGRect(x: layout.center.x - w, y: layout.center.y - l, width: w * 2, height: l * 2)
        ctx.saveGState()
        ctx.addRect(rect)
        ctx.addRect(field.insetBy(dx: -layout.length(1), dy: -layout.length(1)))
        ctx.clip(using: .evenOdd)
        ctx.setFillColor(UIColor(red: 0, green: 0.08, blue: 0.02, alpha: 0.28).cgColor)
        ctx.fill(rect)
        ctx.restoreGState()
        // Soft light from above the centre spot.
        if let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                              colors: [UIColor(red: 1, green: 1, blue: 0.85, alpha: 0.12).cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray,
                              locations: [0, 1]) {
            ctx.drawRadialGradient(g, startCenter: layout.center, startRadius: 0, endCenter: layout.center,
                                   endRadius: max(w, l) * 1.1, options: [])
        }
    }

    private static func concrete(_ ctx: CGContext, _ rect: CGRect, _ layout: PitchLayout, _ rng: inout SeededRandom) {
        ctx.setFillColor(Palette.uiHex(0x9C978E).cgColor)
        ctx.fill(rect)
        let dots = Int(rect.width * rect.height / 18)
        for _ in 0..<dots {
            let x = rng.range(0, Double(rect.width)), y = rng.range(0, Double(rect.height))
            let light = rng.unit() < 0.5
            ctx.setFillColor(UIColor(white: light ? 1 : 0, alpha: CGFloat(rng.range(0.04, 0.14))).cgColor)
            let d = CGFloat(rng.range(0.6, 2.2))
            ctx.fillEllipse(in: CGRect(x: x, y: y, width: Double(d), height: Double(d)))
        }
        // Cracks.
        ctx.setStrokeColor(UIColor(white: 0.15, alpha: 0.35).cgColor)
        ctx.setLineWidth(0.8)
        for _ in 0..<5 {
            var p = CGPoint(x: rng.range(0, Double(rect.width)), y: rng.range(0, Double(rect.height)))
            ctx.move(to: p)
            for _ in 0..<7 {
                p.x += CGFloat(rng.range(-22, 22))
                p.y += CGFloat(rng.range(-22, 22))
                ctx.addLine(to: p)
            }
            ctx.strokePath()
        }
        // Dry leaves.
        let leafColors: [UInt32] = [0xB5651D, 0xD08C2B, 0x8C4A1C, 0xC9A23A]
        for _ in 0..<14 {
            let c = CGPoint(x: rng.range(0, Double(rect.width)), y: rng.range(0, Double(rect.height)))
            let len = layout.length(rng.range(2.4, 4))
            ctx.saveGState()
            ctx.translateBy(x: c.x, y: c.y)
            ctx.rotate(by: CGFloat(rng.range(0, .pi * 2)))
            ctx.setShadow(offset: CGSize(width: 1, height: -1.5), blur: 2, color: UIColor(white: 0, alpha: 0.35).cgColor)
            ctx.setFillColor(Palette.uiHex(leafColors[rng.int(leafColors.count)]).cgColor)
            let leaf = CGMutablePath()
            leaf.move(to: CGPoint(x: -len, y: 0))
            leaf.addQuadCurve(to: CGPoint(x: len, y: 0), control: CGPoint(x: 0, y: len * 0.7))
            leaf.addQuadCurve(to: CGPoint(x: -len, y: 0), control: CGPoint(x: 0, y: -len * 0.7))
            ctx.addPath(leaf)
            ctx.fillPath()
            ctx.setShadow(offset: .zero, blur: 0)
            ctx.setStrokeColor(UIColor(white: 0, alpha: 0.25).cgColor)
            ctx.setLineWidth(0.6)
            ctx.move(to: CGPoint(x: -len * 1.2, y: 0))
            ctx.addLine(to: CGPoint(x: len, y: 0))
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    private static func wood(_ ctx: CGContext, _ rect: CGRect, _ layout: PitchLayout, _ rng: inout SeededRandom) {
        let plank = layout.length(14)
        var y: CGFloat = 0
        var i = 0
        while y < rect.height {
            let tones: [UInt32] = [0xB07A47, 0xA8703E, 0xBA8551, 0xA36B3B]
            ctx.setFillColor(Palette.uiHex(tones[i % tones.count]).cgColor)
            ctx.fill(CGRect(x: 0, y: y, width: rect.width, height: plank))
            ctx.setStrokeColor(UIColor(white: 0, alpha: 0.3).cgColor)
            ctx.setLineWidth(1)
            ctx.move(to: CGPoint(x: 0, y: y))
            ctx.addLine(to: CGPoint(x: rect.width, y: y))
            ctx.strokePath()
            // Grain.
            for _ in 0..<10 {
                let gy = y + CGFloat(rng.range(2, Double(plank) - 2))
                let amp = CGFloat(rng.range(0.5, 2.5))
                ctx.setStrokeColor(UIColor(red: 0.3, green: 0.16, blue: 0.05, alpha: CGFloat(rng.range(0.08, 0.2))).cgColor)
                ctx.setLineWidth(CGFloat(rng.range(0.4, 1.3)))
                ctx.move(to: CGPoint(x: 0, y: gy))
                var x: CGFloat = 0
                while x < rect.width {
                    x += 14
                    ctx.addLine(to: CGPoint(x: x, y: gy + sin(x / 30 + CGFloat(i)) * amp))
                }
                ctx.strokePath()
            }
            y += plank
            i += 1
        }
        // Scratches and an old ink stain.
        for _ in 0..<26 {
            let p = CGPoint(x: rng.range(0, Double(rect.width)), y: rng.range(0, Double(rect.height)))
            let a = rng.range(0, .pi)
            let l = rng.range(8, 40)
            ctx.setStrokeColor(UIColor(white: 1, alpha: CGFloat(rng.range(0.12, 0.3))).cgColor)
            ctx.setLineWidth(0.6)
            ctx.move(to: p)
            ctx.addLine(to: CGPoint(x: p.x + CGFloat(cos(a) * l), y: p.y + CGFloat(sin(a) * l)))
            ctx.strokePath()
        }
        let stain = CGPoint(x: rect.width * 0.82, y: rect.height * 0.18)
        ctx.setFillColor(UIColor(red: 0.1, green: 0.15, blue: 0.4, alpha: 0.18).cgColor)
        ctx.fillEllipse(in: CGRect(x: stain.x, y: stain.y, width: layout.length(5), height: layout.length(3.6)))
    }

    private static func marble(_ ctx: CGContext, _ rect: CGRect, _ layout: PitchLayout, _ rng: inout SeededRandom) {
        ctx.setFillColor(Palette.uiHex(0xEDE8DF).cgColor)
        ctx.fill(rect)
        for _ in 0..<18 {
            var p = CGPoint(x: rng.range(-50, Double(rect.width)), y: rng.range(0, Double(rect.height)))
            ctx.setStrokeColor(UIColor(white: CGFloat(rng.range(0.35, 0.6)), alpha: CGFloat(rng.range(0.12, 0.35))).cgColor)
            ctx.setLineWidth(CGFloat(rng.range(0.4, 2.2)))
            ctx.move(to: p)
            for _ in 0..<6 {
                let next = CGPoint(x: p.x + CGFloat(rng.range(20, 70)), y: p.y + CGFloat(rng.range(-40, 40)))
                ctx.addQuadCurve(to: next, control: CGPoint(x: (p.x + next.x) / 2 + CGFloat(rng.range(-20, 20)),
                                                            y: (p.y + next.y) / 2 + CGFloat(rng.range(-20, 20))))
                p = next
            }
            ctx.strokePath()
        }
        if let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                              colors: [UIColor(white: 1, alpha: 0).cgColor, UIColor(white: 1, alpha: 0.35).cgColor,
                                       UIColor(white: 1, alpha: 0).cgColor] as CFArray,
                              locations: [0.3, 0.5, 0.7]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: rect.height), end: CGPoint(x: rect.width, y: 0), options: [])
        }
    }

    private static func oilcloth(_ ctx: CGContext, _ rect: CGRect, _ layout: PitchLayout, _ rng: inout SeededRandom) {
        ctx.setFillColor(Palette.uiHex(0xF3EEE4).cgColor)
        ctx.fill(rect)
        let cell = layout.length(6)
        var row = 0
        var y: CGFloat = 0
        while y < rect.height {
            var x: CGFloat = 0
            var col = 0
            while x < rect.width {
                if (row + col).isMultiple(of: 2) {
                    ctx.setFillColor(Palette.uiHex(0xC8372D, alpha: 0.88).cgColor)
                    ctx.fill(CGRect(x: x, y: y, width: cell, height: cell))
                } else if !row.isMultiple(of: 2) {
                    ctx.setFillColor(Palette.uiHex(0xC8372D, alpha: 0.32).cgColor)
                    ctx.fill(CGRect(x: x, y: y, width: cell, height: cell))
                }
                x += cell
                col += 1
            }
            y += cell
            row += 1
        }
        ctx.setStrokeColor(UIColor(white: 1, alpha: 0.08).cgColor)
        ctx.setLineWidth(0.5)
        var t: CGFloat = 0
        while t < rect.width + rect.height {
            ctx.move(to: CGPoint(x: t, y: 0))
            ctx.addLine(to: CGPoint(x: t - rect.height, y: rect.height))
            t += 4
        }
        ctx.strokePath()
        if let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                              colors: [UIColor(white: 1, alpha: 0.28).cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray,
                              locations: [0, 1]) {
            ctx.drawRadialGradient(g, startCenter: CGPoint(x: rect.width * 0.3, y: rect.height * 0.75), startRadius: 0,
                                   endCenter: CGPoint(x: rect.width * 0.3, y: rect.height * 0.75), endRadius: rect.width * 0.8, options: [])
        }
    }

    // MARK: Markings

    private enum Ink { case chalk, pen, tape }

    private static func ink(for surface: Surface) -> Ink {
        switch surface {
        case .grass, .schoolyard, .cafeTable: return .chalk
        case .schoolDesk: return .pen
        case .kitchenTable: return .tape
        }
    }

    private static func paintGoalFloors(_ surface: Surface, ctx: CGContext, layout: PitchLayout) {
        for sign in [-1.0, 1.0] {
            let a = layout.point(Vec2(-Arena.goalHalfWidth, Arena.halfLength * sign))
            let b = layout.point(Vec2(Arena.goalHalfWidth, (Arena.halfLength + Arena.goalDepth) * sign))
            let r = CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(b.x - a.x), height: abs(b.y - a.y))
            ctx.setFillColor(UIColor(white: 0, alpha: 0.18).cgColor)
            ctx.fill(r)
        }
    }

    private static func paintMarkings(_ surface: Surface, ctx: CGContext, layout: PitchLayout, rng: inout SeededRandom) {
        let style = ink(for: surface)
        let w = Arena.halfWidth, l = Arena.halfLength
        var paths: [CGPath] = []
        func rect(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double) -> CGPath {
            let a = layout.point(Vec2(x0, y0)), b = layout.point(Vec2(x1, y1))
            return CGPath(rect: CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(b.x - a.x), height: abs(b.y - a.y)), transform: nil)
        }
        paths.append(rect(-w, -l, w, l))
        let half = CGMutablePath()
        half.move(to: layout.point(Vec2(-w, 0)))
        half.addLine(to: layout.point(Vec2(w, 0)))
        paths.append(half)
        let circle = CGMutablePath()
        circle.addEllipse(in: CGRect(x: layout.center.x - layout.length(Arena.centreCircleRadius),
                                     y: layout.center.y - layout.length(Arena.centreCircleRadius),
                                     width: layout.length(Arena.centreCircleRadius * 2),
                                     height: layout.length(Arena.centreCircleRadius * 2)))
        paths.append(circle)
        for sign in [-1.0, 1.0] {
            paths.append(rect(-18, l * sign, 18, (l - 15) * sign))
            paths.append(rect(-10.5, l * sign, 10.5, (l - 5.5) * sign))
            let arc = CGMutablePath()
            let spot = layout.point(Vec2(0, (l - Arena.penaltySpotDistance) * sign))
            // Only the part of the circle outside the penalty area is drawn.
            let a = CGFloat(asin(1 / 8.5))
            let start: CGFloat = sign > 0 ? .pi + a : a
            arc.addArc(center: spot, radius: layout.length(8.5), startAngle: start, endAngle: start + .pi - 2 * a, clockwise: false)
            paths.append(arc)
            for sx in [-1.0, 1.0] {
                let corner = CGMutablePath()
                let c = layout.point(Vec2(w * sx, l * sign))
                let start: CGFloat = sx > 0 ? (sign > 0 ? .pi : .pi / 2) : (sign > 0 ? -.pi / 2 : 0)
                corner.addArc(center: c, radius: layout.length(2), startAngle: start, endAngle: start + .pi / 2, clockwise: false)
                paths.append(corner)
            }
        }
        var spots = [Vec2.zero]
        spots += [-1.0, 1.0].map { Vec2(0, (l - Arena.penaltySpotDistance) * $0) }

        switch style {
        case .chalk:
            let lineWidth = layout.length(0.42)
            for pass in 0..<3 {
                ctx.setStrokeColor(UIColor(white: 1, alpha: pass == 0 ? 0.75 : 0.22).cgColor)
                ctx.setLineWidth(lineWidth * (pass == 0 ? 1 : 1.5))
                for path in paths {
                    let jitter = CGAffineTransform(translationX: CGFloat(rng.jitter(0.7)), y: CGFloat(rng.jitter(0.7)))
                    ctx.addPath(path.copy(using: [jitter]) ?? path)
                    ctx.strokePath()
                }
            }
            ctx.setFillColor(UIColor(white: 1, alpha: 0.8).cgColor)
        case .pen:
            ctx.setStrokeColor(Palette.uiHex(0x1E3A8A, alpha: 0.8).cgColor)
            ctx.setLineWidth(layout.length(0.28))
            for path in paths {
                ctx.addPath(path)
                ctx.strokePath()
            }
            ctx.setStrokeColor(Palette.uiHex(0x1E3A8A, alpha: 0.25).cgColor)
            ctx.setLineWidth(layout.length(0.18))
            for path in paths {
                let wobble = CGAffineTransform(translationX: 0.8, y: -0.6)
                ctx.addPath(path.copy(using: [wobble]) ?? path)
                ctx.strokePath()
            }
            ctx.setFillColor(Palette.uiHex(0x1E3A8A, alpha: 0.85).cgColor)
        case .tape:
            ctx.setStrokeColor(Palette.uiHex(0xB59A62, alpha: 0.6).cgColor)
            ctx.setLineWidth(layout.length(1.15))
            for path in paths {
                ctx.addPath(path)
                ctx.strokePath()
            }
            ctx.setStrokeColor(Palette.uiHex(0xEFE3BF).cgColor)
            ctx.setLineWidth(layout.length(0.95))
            for path in paths {
                ctx.addPath(path)
                ctx.strokePath()
            }
            ctx.setFillColor(Palette.uiHex(0xEFE3BF).cgColor)
        }
        for s in spots {
            let p = layout.point(s)
            let r = layout.length(0.6)
            ctx.fillEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
        }
    }

    // MARK: Boards

    private static func paintBoards(_ surface: Surface, ctx: CGContext, layout: PitchLayout) {
        let w = Arena.halfWidth, l = Arena.halfLength, g = Arena.goalHalfWidth, d = Arena.goalDepth
        let rail = CGMutablePath()
        rail.move(to: layout.point(Vec2(-g, l)))
        rail.addLine(to: layout.point(Vec2(-w, l)))
        rail.addLine(to: layout.point(Vec2(-w, -l)))
        rail.addLine(to: layout.point(Vec2(-g, -l)))
        rail.move(to: layout.point(Vec2(g, -l)))
        rail.addLine(to: layout.point(Vec2(w, -l)))
        rail.addLine(to: layout.point(Vec2(w, l)))
        rail.addLine(to: layout.point(Vec2(g, l)))
        for sign in [-1.0, 1.0] {
            rail.move(to: layout.point(Vec2(-g, l * sign)))
            rail.addLine(to: layout.point(Vec2(-g, (l + d) * sign)))
            rail.addLine(to: layout.point(Vec2(g, (l + d) * sign)))
            rail.addLine(to: layout.point(Vec2(g, l * sign)))
        }
        let (top, edge): (UInt32, UInt32)
        switch surface {
        case .grass: (top, edge) = (0xF4F1E8, 0x1F3A22)
        case .schoolyard: (top, edge) = (0xC9C4BA, 0x6E6A63)
        case .schoolDesk: (top, edge) = (0x7A4A24, 0x3E2410)
        case .cafeTable: (top, edge) = (0xD8B25A, 0x7A5A17)
        case .kitchenTable: (top, edge) = (0xF7F4EE, 0x9C9488)
        }
        let width = layout.length(1.5)
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 5, color: UIColor(white: 0, alpha: 0.45).cgColor)
        ctx.setStrokeColor(Palette.uiHex(edge).cgColor)
        ctx.setLineWidth(width)
        ctx.addPath(rail)
        ctx.strokePath()
        ctx.restoreGState()
        ctx.setStrokeColor(Palette.uiHex(top).cgColor)
        ctx.setLineWidth(width * 0.55)
        ctx.addPath(rail)
        ctx.strokePath()
        if surface == .schoolDesk {
            // The desk boards are school rulers, with their ticks.
            ctx.setStrokeColor(UIColor(white: 1, alpha: 0.35).cgColor)
            ctx.setLineWidth(0.6)
            var y = -l
            while y <= l {
                for sx in [-1.0, 1.0] {
                    let p = layout.point(Vec2(w * sx, y))
                    ctx.move(to: CGPoint(x: p.x - width * 0.2, y: p.y))
                    ctx.addLine(to: CGPoint(x: p.x + width * 0.2, y: p.y))
                }
                y += 2
            }
            ctx.strokePath()
        }
    }

    private static func vignette(ctx: CGContext, rect: CGRect, strength: CGFloat) {
        guard let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                                 colors: [UIColor(white: 0, alpha: 0).cgColor, UIColor(white: 0, alpha: strength).cgColor] as CFArray,
                                 locations: [0.6, 1]) else { return }
        let c = CGPoint(x: rect.midX, y: rect.midY)
        ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c,
                               endRadius: hypot(rect.width, rect.height) / 2, options: [.drawsAfterEndLocation])
    }
}
