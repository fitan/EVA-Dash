// Generates the derivative app icon (1024x1024 PNG) — distinct artwork from upstream.
// usage: swift Tools/make_icon.swift <out.png>

import AppKit
import CoreGraphics
import CoreText
import Foundation

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "assets/eva-icon.png"
let size = 1024
let cs = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                          bytesPerRow: size * 4, space: cs,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
    fatalError("ctx")
}

func color(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> CGColor {
    CGColor(colorSpace: cs, components: [r / 255, g / 255, b / 255, a])!
}

let W = Double(size)
// Top-left origin, y down
ctx.translateBy(x: 0, y: W)
ctx.scaleBy(x: 1, y: -1)

// Base
ctx.setFillColor(color(0, 0, 0))
ctx.fill(CGRect(x: 0, y: 0, width: W, height: W))

// Radial magenta haze
let glow = CGGradient(colorsSpace: cs, colors: [color(255, 40, 110, 0.55), color(120, 0, 40, 0.18), color(0, 0, 0, 0)] as CFArray,
                      locations: [0, 0.45, 1])!
ctx.drawRadialGradient(glow, startCenter: CGPoint(x: W / 2, y: W * 0.48), startRadius: 0,
                       endCenter: CGPoint(x: W / 2, y: W * 0.48), endRadius: W * 0.62, options: [])

let cx = W / 2
let cy = W * 0.48

func octagon(center: CGPoint, radius: Double, rotationDeg: Double) -> CGPath {
    let p = CGMutablePath()
    for k in 0..<8 {
        let a = (rotationDeg + Double(k) * 45) * .pi / 180
        let pt = CGPoint(x: center.x + cos(a) * radius, y: center.y + sin(a) * radius)
        if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
    }
    p.closeSubpath()
    return p
}

// Outer octagon plate
let plate = octagon(center: CGPoint(x: cx, y: cy), radius: 318, rotationDeg: 22.5)
ctx.setFillColor(color(8, 4, 14, 0.96))
ctx.addPath(plate); ctx.fillPath()

// Layered magenta bloom + core outline
for (w, a) in [(46.0, 0.06), (30.0, 0.12), (16.0, 0.28)] {
    ctx.setStrokeColor(color(255, 30, 90, a))
    ctx.setLineWidth(w)
    ctx.addPath(plate); ctx.strokePath()
}
ctx.setStrokeColor(color(255, 40, 100, 1))
ctx.setLineWidth(12)
ctx.addPath(plate); ctx.strokePath()

// Inner green honeycomb-ish ring
let inner = octagon(center: CGPoint(x: cx, y: cy), radius: 262, rotationDeg: 22.5)
ctx.setStrokeColor(color(57, 255, 40, 0.85))
ctx.setLineWidth(6)
ctx.addPath(inner); ctx.strokePath()

// Four trapezoid clamps with energy bars
for deg in [45.0, 135.0, 225.0, 315.0] {
    let a = deg * .pi / 180
    let dist = 352.0
    let px = cx + cos(a) * dist
    let py = cy + sin(a) * dist
    let tx = -sin(a), ty = cos(a)
    let nx = cos(a), ny = sin(a)
    let halfOut = 62.0, halfIn = 44.0, thick = 24.0

    let jaw = CGMutablePath()
    jaw.move(to: CGPoint(x: px - tx * halfOut - nx * thick, y: py - ty * halfOut - ny * thick))
    jaw.addLine(to: CGPoint(x: px + tx * halfOut - nx * thick, y: py + ty * halfOut - ny * thick))
    jaw.addLine(to: CGPoint(x: px + tx * halfIn + nx * thick, y: py + ty * halfIn + ny * thick))
    jaw.addLine(to: CGPoint(x: px - tx * halfIn + nx * thick, y: py - ty * halfIn + ny * thick))
    jaw.closeSubpath()
    ctx.setFillColor(color(30, 18, 44, 0.98))
    ctx.addPath(jaw); ctx.fillPath()
    ctx.setStrokeColor(color(240, 240, 248, 0.95))
    ctx.setLineWidth(5)
    ctx.addPath(jaw); ctx.strokePath()

    ctx.setStrokeColor(color(57, 255, 40, 0.95))
    ctx.setLineWidth(11)
    ctx.setLineCap(.round)
    ctx.move(to: CGPoint(x: px - tx * 34, y: py - ty * 34))
    ctx.addLine(to: CGPoint(x: px + tx * 34, y: py + ty * 34))
    ctx.strokePath()
}

// "01" hero glyph
func drawText(_ s: String, at point: CGPoint, size fontSize: CGFloat, fontName: String,
              color c: CGColor, glow: CGColor?) {
    let font = CTFontCreateWithName(fontName as CFString, fontSize, nil)
    var attrs: [NSAttributedString.Key: Any] = [
        .init(kCTFontAttributeName as String): font,
        .init(kCTForegroundColorAttributeName as String): c,
    ]
    if let glow { attrs[.init(kCTStrokeColorAttributeName as String)] = glow }
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
    var ascent: CGFloat = 0, descent: CGFloat = 0, lead: CGFloat = 0
    let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &lead))
    ctx.saveGState()
    ctx.textMatrix = CGAffineTransform(a: 1, b: 0, c: -0.18, d: -1, tx: 0, ty: 0)
    ctx.textPosition = CGPoint(x: point.x - width / 2, y: point.y + (ascent - descent) / 2)
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

drawText("01", at: CGPoint(x: cx, y: cy - 6), size: 300,
         fontName: "AvenirNext-HeavyItalic", color: color(255, 255, 255), glow: nil)
drawText("E V A", at: CGPoint(x: cx, y: cy + 168), size: 74,
         fontName: "AvenirNext-Heavy", color: color(57, 255, 40, 0.95), glow: nil)

// Bottom hazard ticks
let tickY = W * 0.90
var i = 0
while i < 13 {
    let x = W * 0.10 + Double(i) * (W * 0.80 / 12.0)
    ctx.setFillColor(i % 3 == 0 ? color(57, 255, 40, 0.9) : color(255, 30, 90, 0.85))
    ctx.fill(CGRect(x: x - 14, y: tickY, width: 28, height: 16))
    i += 1
}

guard let img = ctx.makeImage() else { fatalError("image") }
let rep = NSBitmapImageRep(cgImage: img)
guard let png = rep.representation(using: .png, properties: [:]) else { fatalError("png") }
try png.write(to: URL(fileURLWithPath: out))
print("wrote \(out)")
