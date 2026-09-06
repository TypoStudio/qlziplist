// Frames the raw Quick Look screenshot for the README.
// Run with: swift Icon/make-demo.swift <raw.png> <out.png>
import AppKit

let args = CommandLine.arguments
let source = NSImage(contentsOfFile: args[1])!
let rep = source.representations[0]
let width = CGFloat(rep.pixelsWide)
let height = CGFloat(rep.pixelsHigh)
source.size = NSSize(width: width, height: height)   // draw in pixels, not points

// Drop qlmanage's "[DEBUG]" title bar at the top and the blank run below the
// last row. NSImage crops from a bottom-left origin, so convert from top-down.
let chrome: CGFloat = 82
let trimBottom: CGFloat = 186
let cropped = NSRect(x: 0, y: trimBottom, width: width, height: height - chrome - trimBottom)
let margin: CGFloat = 60
let canvas = NSSize(width: cropped.width + margin * 2, height: cropped.height + margin * 2)

let out = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(canvas.width), pixelsHigh: Int(canvas.height),
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: out)

let frame = NSRect(x: margin, y: margin, width: cropped.width, height: cropped.height)
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
shadow.shadowBlurRadius = 44
shadow.shadowOffset = NSSize(width: 0, height: -14)
shadow.set()
NSColor.white.setFill()
NSBezierPath(roundedRect: frame, xRadius: 28, yRadius: 28).fill()
NSGraphicsContext.restoreGraphicsState()

NSBezierPath(roundedRect: frame, xRadius: 28, yRadius: 28).addClip()
source.draw(in: frame, from: cropped, operation: .sourceOver, fraction: 1)

NSGraphicsContext.restoreGraphicsState()
try! out.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[2]))
print("wrote \(args[2])  \(Int(canvas.width))x\(Int(canvas.height))")
