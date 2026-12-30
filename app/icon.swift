// Draws the app icon. Regenerate with:  swift app/icon.swift && iconutil -c icns AppIcon.iconset -o app/AppIcon.icns
import AppKit

let rgb = CGColorSpace(name: CGColorSpace.sRGB)!
func color(_ hex: Int, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: rgb, components: [CGFloat(hex >> 16 & 255) / 255, CGFloat(hex >> 8 & 255) / 255, CGFloat(hex & 255) / 255, a])!
}
func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> CGPath {
    CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil)
}

/// 1024-unit canvas, origin bottom left.
func draw(_ c: CGContext) {
    func fill(_ p: CGPath, _ top: Int, _ bottom: Int) {
        let b = p.boundingBox
        c.saveGState(); c.addPath(p); c.clip()
        c.drawLinearGradient(CGGradient(colorsSpace: rgb, colors: [color(top), color(bottom)] as CFArray, locations: nil)!,
                             start: CGPoint(x: b.minX, y: b.maxY), end: CGPoint(x: b.maxX, y: b.minY), options: [])
        c.restoreGState()
    }
    func glow(_ hex: Int, _ radius: CGFloat, _ body: () -> Void) {
        c.saveGState()
        c.setShadow(offset: .zero, blur: radius * c.ctm.a, color: color(hex, 0.8))
        c.beginTransparencyLayer(auxiliaryInfo: nil); body(); c.endTransparencyLayer()
        c.restoreGState()
    }
    // tile
    let tile = box(100, 100, 824, 824, 186)
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -10 * c.ctm.a), blur: 24 * c.ctm.a, color: color(0, 0.35))
    c.addPath(tile); c.setFillColor(color(0x14122B)); c.fillPath()
    c.restoreGState()
    fill(tile, 0x3B2A8C, 0x0A0D1F)
    c.addPath(tile); c.clip()
    // light behind the phone
    c.drawRadialGradient(CGGradient(colorsSpace: rgb, colors: [color(0x25E6A5, 0.38), color(0x25E6A5, 0)] as CFArray, locations: nil)!,
                         startCenter: CGPoint(x: 512, y: 550), startRadius: 0, endCenter: CGPoint(x: 512, y: 550), endRadius: 430, options: [])
    // cable and plug
    glow(0x29D3FF, 40) {
        c.setStrokeColor(color(0x29D3FF)); c.setLineWidth(40); c.setLineCap(.round)
        c.move(to: CGPoint(x: 512, y: 270))
        c.addCurve(to: CGPoint(x: 950, y: 190), control1: CGPoint(x: 512, y: 110), control2: CGPoint(x: 720, y: 190))
        c.strokePath()
    }
    fill(box(456, 232, 112, 84, 24), 0xF4F7FF, 0xB9C4E6)
    // antennae
    glow(0x4DFFB0, 24) {
        c.setStrokeColor(color(0x4DFFB0)); c.setLineWidth(34); c.setLineCap(.round)
        for s in [-1.0, 1.0] as [CGFloat] {
            c.move(to: CGPoint(x: 512 + s * 92, y: 770)); c.addLine(to: CGPoint(x: 512 + s * 140, y: 846)); c.strokePath()
        }
    }
    // phone body
    glow(0x2BE8B0, 50) { fill(box(332, 310, 360, 480, 84), 0x7DFFB2, 0x12BFD6) }
    // screen with a face
    fill(box(368, 346, 288, 408, 54), 0x1B1A3A, 0x0A0C1C)
    glow(0x7DFFB2, 30) {
        c.setFillColor(color(0xCFFFE4))
        for x in [418, 540] as [CGFloat] { c.addPath(box(x, 556, 66, 92, 33)); c.fillPath() }
        c.setStrokeColor(color(0xCFFFE4)); c.setLineWidth(26); c.setLineCap(.round)
        c.move(to: CGPoint(x: 456, y: 474))
        c.addQuadCurve(to: CGPoint(x: 568, y: 474), control: CGPoint(x: 512, y: 422)); c.strokePath()
    }
}

let dir = "AppIcon.iconset"
try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
for pt in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = pt * scale
        let c = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: rgb,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024)
        draw(c)
        let png = NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
        try png.write(to: URL(fileURLWithPath: "\(dir)/icon_\(pt)x\(pt)\(scale == 2 ? "@2x" : "").png"))
    }
}
