import AppKit

let canvas: CGFloat = 1024
let tileInset: CGFloat = 100
let tileCorner: CGFloat = 190
let bubbleRect = NSRect(x: 222, y: 380, width: 580, height: 400)
let bubbleCorner: CGFloat = 140
let barWidth: CGFloat = 46
let barGap: CGFloat = 36
let barHeights: [CGFloat] = [96, 176, 260, 176, 96]
let gradientTop = NSColor(srgbRed: 0.16, green: 0.66, blue: 0.95, alpha: 1)
let gradientBottom = NSColor(srgbRed: 0.36, green: 0.24, blue: 0.96, alpha: 1)
let barColor = NSColor(srgbRed: 0.33, green: 0.26, blue: 0.95, alpha: 1)

func bubblePath() -> NSBezierPath {
    let path = NSBezierPath(roundedRect: bubbleRect, xRadius: bubbleCorner, yRadius: bubbleCorner)
    let tail = NSBezierPath()
    tail.move(to: NSPoint(x: 330, y: bubbleRect.minY + 6))
    tail.curve(to: NSPoint(x: 262, y: 262), controlPoint1: NSPoint(x: 322, y: 320), controlPoint2: NSPoint(x: 300, y: 284))
    tail.curve(to: NSPoint(x: 470, y: bubbleRect.minY + 6), controlPoint1: NSPoint(x: 360, y: 276), controlPoint2: NSPoint(x: 420, y: 330))
    tail.close()
    path.append(tail)
    return path
}

func draw(into size: Int) -> Data? {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    let scale = CGFloat(size) / canvas
    let transform = NSAffineTransform()
    transform.scale(by: scale)
    transform.concat()

    let tileRect = NSRect(x: tileInset, y: tileInset, width: canvas - 2 * tileInset, height: canvas - 2 * tileInset)
    let tile = NSBezierPath(roundedRect: tileRect, xRadius: tileCorner, yRadius: tileCorner)

    NSGraphicsContext.saveGraphicsState()
    let tileShadow = NSShadow()
    tileShadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
    tileShadow.shadowOffset = NSSize(width: 0, height: -14)
    tileShadow.shadowBlurRadius = 28
    tileShadow.set()
    gradientBottom.setFill()
    tile.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGradient(starting: gradientBottom, ending: gradientTop)?.draw(in: tile, angle: 62)

    NSGraphicsContext.saveGraphicsState()
    let bubbleShadow = NSShadow()
    bubbleShadow.shadowColor = NSColor.black.withAlphaComponent(0.22)
    bubbleShadow.shadowOffset = NSSize(width: 0, height: -10)
    bubbleShadow.shadowBlurRadius = 22
    bubbleShadow.set()
    NSColor.white.setFill()
    bubblePath().fill()
    NSGraphicsContext.restoreGraphicsState()

    barColor.setFill()
    let count = CGFloat(barHeights.count)
    let totalWidth = count * barWidth + (count - 1) * barGap
    var originX = bubbleRect.midX - totalWidth / 2
    for height in barHeights {
        let bar = NSRect(x: originX, y: bubbleRect.midY - height / 2, width: barWidth, height: height)
        NSBezierPath(roundedRect: bar, xRadius: barWidth / 2, yRadius: barWidth / 2).fill()
        originX += barWidth + barGap
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

let outputDirectory = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.iconset"
try FileManager.default.createDirectory(atPath: outputDirectory, withIntermediateDirectories: true)

let variants: [(name: String, pixels: Int)] = [
    ("icon_16x16", 16), ("icon_16x16@2x", 32),
    ("icon_32x32", 32), ("icon_32x32@2x", 64),
    ("icon_128x128", 128), ("icon_128x128@2x", 256),
    ("icon_256x256", 256), ("icon_256x256@2x", 512),
    ("icon_512x512", 512), ("icon_512x512@2x", 1024)
]
for variant in variants {
    guard let png = draw(into: variant.pixels) else { fatalError("render failed: \(variant.name)") }
    try png.write(to: URL(fileURLWithPath: "\(outputDirectory)/\(variant.name).png"))
}
print("iconset: \(outputDirectory)")
