// Renders docs/lights.png: every light preset as the app draws it, on light and dark menu bars.
// Compiled together with PilotLight.swift by docs/make_images.sh, so it uses the app's real renderLight().
import Cocoa

let rowH: CGFloat = 34, top: CGFloat = 46, width: CGFloat = 640
let base: [String: Any] = [K.size: 12.0, K.onOpacity: 1.0, K.offOpacity: 1.0, K.onColor: "#34C759", K.offColor: "", K.pill: false, K.imageTemplate: false]
// Outside the app bundle, point the Flame preset at the repo's copies of its images.
let rows = presets.flatMap { $0 }.map { p in
    Preset(name: p.name, values: p.values.mapValues { v in (v as? String).map { $0.hasPrefix("flame-") ? "icon/" + $0 : $0 } ?? v })
}

func text(_ s: String, _ p: NSPoint, size: CGFloat, weight: NSFont.Weight = .regular, color: NSColor = .labelColor) {
    NSAttributedString(string: s, attributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color]).draw(at: p)
}

func strip(_ x: CGFloat, _ y: CGFloat, dark: Bool, _ images: [NSImage]) {
    let r = NSRect(x: x, y: y + 4, width: 200, height: rowH - 8)
    (dark ? NSColor(white: 0.16, alpha: 1) : NSColor(white: 0.90, alpha: 1)).setFill()
    NSBezierPath(roundedRect: r, xRadius: 6, yRadius: 6).fill()
    for (i, img) in images.enumerated() {
        let shown = img.isTemplate ? tinted(img, dark ? .white : .black) : img
        let cx = r.minX + r.width * (i == 0 ? 0.33 : 0.67)
        shown.draw(in: NSRect(x: cx - img.size.width / 2, y: r.midY - img.size.height / 2, width: img.size.width, height: img.size.height),
                   from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }
}

let height = top + rowH * CGFloat(rows.count) + 14
let image = NSImage(size: NSSize(width: width, height: height), flipped: true) { _ in
    NSColor.white.setFill()
    NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: width, height: height), xRadius: 14, yRadius: 14).fill()
    let label = NSColor(white: 0.1, alpha: 1), secondary = NSColor(white: 0.45, alpha: 1)
    text("Preset", NSPoint(x: 20, y: 16), size: 12, weight: .semibold, color: secondary)
    text("Light menu bar · running, stopped", NSPoint(x: 210, y: 16), size: 12, weight: .semibold, color: secondary)
    text("Dark menu bar", NSPoint(x: 422, y: 16), size: 12, weight: .semibold, color: secondary)
    for (i, preset) in rows.enumerated() {
        let y = top + rowH * CGFloat(i)
        UserDefaults.standard.register(defaults: base.merging(preset.values) { $1 })
        let images = [renderLight(true), renderLight(false)]
        text(preset.name, NSPoint(x: 20, y: y + 9), size: 13, color: label)
        strip(200, y, dark: false, images)
        strip(420, y, dark: true, images)
    }
    return true
}

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width * 2), pixelsHigh: Int(height * 2), bitsPerSample: 8, samplesPerPixel: 4,
                           hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = image.size // 2x pixels for Retina
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
image.draw(in: NSRect(origin: .zero, size: image.size))
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "docs/lights.png"))
print("docs/lights.png")
