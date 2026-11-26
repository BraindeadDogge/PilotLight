// Joins a menu bar crop (just the PilotLight item) and its open menu into one picture, so no other menu bar icons show.
// Usage: compose <item.png> <menu.png> <out.png>
import Cocoa

let a = CommandLine.arguments
let item = NSImage(contentsOfFile: a[1])!, menu = NSImage(contentsOfFile: a[2])!
let itemRep = NSBitmapImageRep(data: item.tiffRepresentation!)!
let bar = itemRep.colorAt(x: 1, y: 1) ?? .windowBackgroundColor // the menu bar's own color, extended to the full width
let pad: CGFloat = 18
let size = NSSize(width: menu.size.width, height: item.size.height + menu.size.height)
let out = NSImage(size: size, flipped: true) { _ in
    bar.setFill()
    NSRect(x: 0, y: 0, width: size.width, height: item.size.height).fill()
    item.draw(in: NSRect(x: pad, y: 0, width: item.size.width, height: item.size.height), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    menu.draw(in: NSRect(x: 0, y: item.size.height - 6, width: menu.size.width, height: menu.size.height), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    return true
}
let scale = CGFloat(itemRep.pixelsHigh) / item.size.height
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = size
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
out.draw(in: NSRect(origin: .zero, size: size))
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[3]))
