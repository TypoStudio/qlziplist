// Renders assets/title.png. Run with: swift Icon/make-banner.swift
import AppKit

let width: CGFloat = 2560
let height: CGFloat = 800

func rgb(_ r: Int, _ g: Int, _ b: Int, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: a)
}

let ink = rgb(10, 10, 18)
let inkWarm = rgb(27, 24, 54)
let violet = rgb(150, 140, 250)
let violetSoft = rgb(198, 162, 248)
let glow = rgb(124, 92, 255)
let panelFill = rgb(18, 17, 33)
let panelEdge = rgb(52, 46, 92)

func newRep(_ w: CGFloat, _ h: CGFloat) -> NSBitmapImageRep {
    NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(w), pixelsHigh: Int(h),
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
}

func draw(into rep: NSBitmapImageRep, _ body: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    body()
    NSGraphicsContext.restoreGraphicsState()
}

/// Renders `text` on its own layer and tints it with a vertical gradient.
func gradientText(_ text: String, font: NSFont, from: NSColor, to: NSColor, at point: NSPoint) -> NSImage {
    let rep = newRep(width, height)
    draw(into: rep) {
        text.draw(at: point, withAttributes: [.font: font, .foregroundColor: NSColor.white])
        NSGraphicsContext.current?.compositingOperation = .sourceAtop
        NSGradient(starting: from, ending: to)!
            .draw(in: NSRect(x: 0, y: 0, width: width, height: height), angle: 90)
    }
    let image = NSImage(size: NSSize(width: width, height: height))
    image.addRepresentation(rep)
    return image
}

let banner = newRep(width, height)
draw(into: banner) {
    let full = NSRect(x: 0, y: 0, width: width, height: height)
    NSGradient(starting: ink, ending: inkWarm)!.draw(in: full, angle: 0)

    // Violet bloom behind the illustration.
    let bloom = NSPoint(x: 1900, y: 470)
    NSGradient(starting: glow.withAlphaComponent(0.30), ending: glow.withAlphaComponent(0))!
        .draw(fromCenter: bloom, radius: 0, toCenter: bloom, radius: 760, options: [])

    // Wordmark and tagline.
    gradientText("QLZipList",
                 font: .systemFont(ofSize: 150, weight: .heavy),
                 from: rgb(150, 158, 190), to: .white,
                 at: NSPoint(x: 190, y: 205)).draw(in: full)
    "Look inside any archive — a full file tree, right from Finder".draw(
        at: NSPoint(x: 196, y: 128),
        withAttributes: [.font: NSFont.systemFont(ofSize: 46, weight: .bold),
                         .foregroundColor: rgb(142, 152, 188)])

    // Illustration: a preview panel with a tree, plus the neon box glyph.
    let panel = NSRect(x: 1655, y: 250, width: 740, height: 430)
    let panelPath = NSBezierPath(roundedRect: panel, xRadius: 26, yRadius: 26)
    panelFill.setFill(); panelPath.fill()
    panelEdge.setStroke(); panelPath.lineWidth = 3; panelPath.stroke()

    struct Row { let indent: CGFloat; let width: CGFloat; let folder: Bool }
    let rows = [Row(indent: 0, width: 300, folder: true),
                Row(indent: 60, width: 240, folder: true),
                Row(indent: 120, width: 300, folder: false),
                Row(indent: 120, width: 250, folder: false),
                Row(indent: 60, width: 210, folder: false)]
    let barHeight: CGFloat = 26
    let gap: CGFloat = 34
    var y = panel.maxY - 78
    for row in rows {
        let x = panel.minX + 64 + row.indent
        // Leading square stands in for the folder / file icon.
        (row.folder ? violet : rgb(96, 104, 148)).setFill()
        NSBezierPath(roundedRect: NSRect(x: x, y: y, width: barHeight, height: barHeight),
                     xRadius: 7, yRadius: 7).fill()
        (row.folder ? violetSoft : rgb(126, 134, 176)).withAlphaComponent(row.folder ? 0.95 : 0.7).setFill()
        NSBezierPath(roundedRect: NSRect(x: x + 44, y: y + 4, width: row.width, height: barHeight - 8),
                     xRadius: 9, yRadius: 9).fill()
        // Size column on the right.
        rgb(84, 90, 130).setFill()
        NSBezierPath(roundedRect: NSRect(x: panel.maxX - 170, y: y + 4, width: 106, height: barHeight - 8),
                     xRadius: 9, yRadius: 9).fill()
        y -= barHeight + gap
    }

    let config = NSImage.SymbolConfiguration(pointSize: 300, weight: .regular)
        .applying(NSImage.SymbolConfiguration(paletteColors: [violetSoft]))
    if let symbol = NSImage(systemSymbolName: "shippingbox", accessibilityDescription: nil)?
        .withSymbolConfiguration(config) {
        let size = symbol.size
        let box = NSRect(x: 1355, y: 380, width: size.width, height: size.height)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = glow.withAlphaComponent(0.85)
        shadow.shadowBlurRadius = 40
        shadow.shadowOffset = .zero
        shadow.set()
        symbol.draw(in: box, from: .zero, operation: .sourceOver, fraction: 0.6)
        NSGraphicsContext.restoreGraphicsState()
        symbol.draw(in: box)
    }
}

try! banner.representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: "assets/title.png"))
print("wrote assets/title.png")
