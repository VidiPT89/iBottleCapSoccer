import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// Paints the app icon: a cap seen from above on striped grass, with the ball beside it.
let size = 1024
let s = CGFloat(size)
guard let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                          space: CGColorSpace(name: CGColorSpace.sRGB)!,
                          bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { exit(1) }

// Grass with mown stripes and a soft vignette.
for i in 0..<8 {
    ctx.setFillColor(CapArt.color(i.isMultiple(of: 2) ? 0x2F8A3A : 0x2A7C34))
    ctx.fill(CGRect(x: 0, y: CGFloat(i) * s / 8, width: s, height: s / 8))
}
ctx.setStrokeColor(CGColor(gray: 1, alpha: 0.85))
ctx.setLineWidth(14)
ctx.strokeEllipse(in: CGRect(x: s * 0.62, y: -s * 0.25, width: s * 0.75, height: s * 0.75))
if let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                      colors: [CGColor(gray: 0, alpha: 0), CGColor(gray: 0, alpha: 0.38)] as CFArray, locations: [0.55, 1]) {
    ctx.drawRadialGradient(g, startCenter: CGPoint(x: s / 2, y: s / 2), startRadius: 0,
                           endCenter: CGPoint(x: s / 2, y: s / 2), endRadius: s * 0.75, options: [.drawsAfterEndLocation])
}

// The shape is drawn exactly under the piece, so only its shadow shows.
func shadow(_ path: CGPath, blur: CGFloat) {
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 18, height: -26), blur: blur, color: CGColor(gray: 0, alpha: 0.55))
    ctx.setFillColor(CGColor(gray: 0.5, alpha: 1))
    ctx.addPath(path)
    ctx.fillPath()
    ctx.restoreGState()
}

let cap = CapDesign(id: "icon", motif: .star, base: 0xD9541E, ink: 0xFFF1DC, rarity: .common, condition: .starter)
let capRect = CGRect(x: s * 0.14, y: s * 0.2, width: s * 0.62, height: s * 0.62)
let ballRect = CGRect(x: s * 0.66, y: s * 0.12, width: s * 0.22, height: s * 0.22)
shadow(CGPath(ellipseIn: ballRect, transform: nil), blur: 30)
CapArt.drawBall(in: ctx, rect: ballRect)
shadow(CapArt.crownPath(center: CGPoint(x: capRect.midX, y: capRect.midY), radius: capRect.width / 2), blur: 46)
CapArt.drawCap(cap, in: ctx, rect: capRect, light: CGPoint(x: -0.4, y: 0.45))

guard let image = ctx.makeImage() else { exit(1) }
for path in CommandLine.arguments.dropFirst() {
    let url = URL(fileURLWithPath: path)
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { exit(1) }
    CGImageDestinationAddImage(dest, image, nil)
    CGImageDestinationFinalize(dest)
}
