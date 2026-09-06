// Renders App/AppIcon.icns. Run with: swift Icon/make-icon.swift
//
// The glyph is the `shippingbox` SF Symbol, matching the one the app window
// shows. Note that Apple's SF Symbols license does not permit SF Symbols in app
// icons, so a public release should replace this with original artwork.
import AppKit

let canvas: CGFloat = 1024
let plate: CGFloat = 824                       // macOS icons sit inset in the canvas
let inset = (canvas - plate) / 2

func rgb(_ r: Int, _ g: Int, _ b: Int, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: a)
}

let plateCenter = rgb(28, 25, 46)
let plateEdge = rgb(8, 8, 16)
let glyphTop = rgb(150, 140, 250)
let glyphBottom = rgb(198, 162, 248)
let glow = rgb(124, 92, 255)

func bitmap(_ side: CGFloat) -> NSBitmapImageRep {
    NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(side), pixelsHigh: Int(side),
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
}

func draw(into rep: NSBitmapImageRep, _ body: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    body()
    NSGraphicsContext.restoreGraphicsState()
}

// The glyph is tinted on its own transparent layer, so the gradient can be
// composited with .sourceAtop without touching the plate underneath.
let config = NSImage.SymbolConfiguration(pointSize: 470, weight: .regular)
    .applying(NSImage.SymbolConfiguration(paletteColors: [.white]))
guard let symbol = NSImage(systemSymbolName: "shippingbox", accessibilityDescription: nil)?
    .withSymbolConfiguration(config) else {
    fatalError("shippingbox symbol unavailable")
}

let glyphRep = bitmap(canvas)
draw(into: glyphRep) {
    let size = symbol.size
    symbol.draw(in: NSRect(x: (canvas - size.width) / 2, y: (canvas - size.height) / 2,
                           width: size.width, height: size.height))
    NSGraphicsContext.current?.compositingOperation = .sourceAtop
    NSGradient(starting: glyphBottom, ending: glyphTop)!
        .draw(in: NSRect(x: 0, y: 0, width: canvas, height: canvas), angle: 90)
}
let glyph = NSImage(size: NSSize(width: canvas, height: canvas))
glyph.addRepresentation(glyphRep)

let iconRep = bitmap(canvas)
draw(into: iconRep) {
    let plateRect = NSRect(x: inset, y: inset, width: plate, height: plate)
    let radius = plate * 0.2237
    NSBezierPath(roundedRect: plateRect, xRadius: radius, yRadius: radius).addClip()

    // Radial falloff: lifted around the glyph, near-black in the corners.
    let mid = NSPoint(x: canvas / 2, y: canvas / 2)
    NSGradient(starting: plateCenter, ending: plateEdge)!
        .draw(fromCenter: mid, radius: 0, toCenter: mid, radius: plate * 0.72, options: [])

    // Bloom first, then the same glyph again unshadowed so the stroke stays crisp.
    let full = NSRect(x: 0, y: 0, width: canvas, height: canvas)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = glow.withAlphaComponent(0.8)
    shadow.shadowBlurRadius = 46
    shadow.shadowOffset = .zero
    shadow.set()
    glyph.draw(in: full, from: .zero, operation: .sourceOver, fraction: 0.55)
    NSGraphicsContext.restoreGraphicsState()
    glyph.draw(in: full)
}

let png = URL(fileURLWithPath: "/tmp/qlziplist-icon-1024.png")
try! iconRep.representation(using: .png, properties: [:])!.write(to: png)
print("wrote \(png.path)")
