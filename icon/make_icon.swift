// Draws the PilotLight icon (a pilot flame with a green core) and writes icon/AppIcon.icns.
// Run: swift icon/make_icon.swift
import Cocoa

func hex(_ v: Int, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: a)
}

// Flame: a round bulb below and a tip that leans slightly, like a live flame. Flipped coordinates (y grows down).
func flame(tipY: CGFloat, bulbY: CGFloat, r: CGFloat, lean: CGFloat) -> NSBezierPath {
    let x: CGFloat = 512, p = NSBezierPath()
    let h = bulbY - tipY, tip = NSPoint(x: x + lean, y: tipY)
    p.move(to: tip)
    p.curve(to: NSPoint(x: x + r, y: bulbY), controlPoint1: NSPoint(x: tip.x + r * 0.05, y: tipY + h * 0.4), controlPoint2: NSPoint(x: x + r, y: bulbY - h * 0.38))
    p.appendArc(withCenter: NSPoint(x: x, y: bulbY), radius: r, startAngle: 0, endAngle: 180, clockwise: false)
    p.curve(to: tip, controlPoint1: NSPoint(x: x - r, y: bulbY - h * 0.5), controlPoint2: NSPoint(x: tip.x - r * 0.55, y: tipY + h * 0.22))
    p.close()
    return p
}

func draw() {
    // Apple's macOS icon grid: 824pt rounded square centered in 1024.
    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    NSGradient(starting: hex(0x34343A), ending: hex(0x111114))!.draw(in: tile, angle: 90)
    tile.addClip()

    // Warm-blue glow the flame casts on the tile.
    NSGradient(colors: [hex(0x3A7BFF, 0.42), hex(0x3A7BFF, 0)])!
        .draw(fromCenter: NSPoint(x: 512, y: 600), radius: 0, toCenter: NSPoint(x: 512, y: 600), radius: 330, options: [])

    // Burner slot.
    hex(0x2A2A2E).setFill()
    NSBezierPath(roundedRect: NSRect(x: 382, y: 792, width: 260, height: 34), xRadius: 17, yRadius: 17).fill()
    hex(0x4A4A50).setFill()
    NSBezierPath(roundedRect: NSRect(x: 382, y: 792, width: 260, height: 4), xRadius: 2, yRadius: 2).fill()

    drawFlame(lit: true)
}

// Lit: blue flame, green core. Stale: the same flame gone grey and cold.
func drawFlame(lit: Bool) {
    NSGradient(starting: hex(lit ? 0x2C5BF0 : 0x6E6E73), ending: hex(lit ? 0xA9D4FF : 0xC7C7CC))!
        .draw(in: flame(tipY: 222, bulbY: 636, r: 142, lean: 34), angle: -90)
    NSGradient(starting: hex(lit ? 0x2FC457 : 0x48484A), ending: hex(lit ? 0xD2FADC : 0x8E8E93))!
        .draw(in: flame(tipY: 420, bulbY: 660, r: 76, lean: 16), angle: -90)
}

// Draws `body` (in 1024-space, y down) cropped to `crop`, into a PNG `height` pixels tall.
func png(_ crop: NSRect, height: Int, to url: URL, _ body: () -> Void) {
    let scale = CGFloat(height) / crop.height
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int((crop.width * scale).rounded()), pixelsHigh: height, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = ctx
    ctx.cgContext.translateBy(x: 0, y: CGFloat(height))
    ctx.cgContext.scaleBy(x: scale, y: -scale) // flip: y grows down, as the drawing assumes
    ctx.cgContext.translateBy(x: -crop.minX, y: -crop.minY)
    body()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: url)
}

let dir = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon")
let iconset = dir.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try! FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

for (points, scale) in [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)] {
    let name = scale == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
    png(NSRect(x: 0, y: 0, width: 1024, height: 1024), height: points * scale, to: iconset.appendingPathComponent(name), draw)
}

png(NSRect(x: 0, y: 0, width: 1024, height: 1024), height: 256, to: dir.appendingPathComponent("AppIcon.png"), draw) // for the README

// Flame marks without the tile, for the menu bar (Settings → Light → Image).
let flameCrop = NSRect(x: 352, y: 210, width: 320, height: 586)
png(flameCrop, height: 128, to: dir.appendingPathComponent("flame-lit.png")) { drawFlame(lit: true) }
png(flameCrop, height: 128, to: dir.appendingPathComponent("flame-stale.png")) { drawFlame(lit: false) }
print(iconset.path)
