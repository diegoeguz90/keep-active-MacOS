import AppKit
import Foundation

// Renders a macOS-style squircle app icon at a given pixel size.
func renderIcon(pixelSize: Int) -> Data? {
    let size = CGFloat(pixelSize)
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelSize,
        pixelsHigh: pixelSize,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else { return nil }

    rep.size = NSSize(width: size, height: size)

    NSGraphicsContext.saveGraphicsState()
    guard let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
    NSGraphicsContext.current = context

    let cg = context.cgContext
    cg.setAllowsAntialiasing(true)
    cg.setShouldAntialias(true)

    // Standard macOS icon inset (~9.7% margin on each side for drop shadow / grid alignment)
    let inset = size * 0.0975
    let iconRect = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let cornerRadius = iconRect.width * 0.225

    // Subtle outer shadow
    cg.saveGState()
    let shadowColor = NSColor.black.withAlphaComponent(0.28).cgColor
    cg.setShadow(offset: CGSize(width: 0, height: -size * 0.02), blur: size * 0.035, color: shadowColor)
    let squirclePath = NSBezierPath(roundedRect: iconRect, xRadius: cornerRadius, yRadius: cornerRadius)
    NSColor.black.setFill()
    squirclePath.fill()
    cg.restoreGState()

    // Clip to squircle for gradient background
    cg.saveGState()
    squirclePath.addClip()

    // Rich teal-to-emerald-to-indigo diagonal gradient
    let colors = [
        NSColor(calibratedRed: 0.05, green: 0.72, blue: 0.56, alpha: 1.0).cgColor,
        NSColor(calibratedRed: 0.04, green: 0.52, blue: 0.68, alpha: 1.0).cgColor,
        NSColor(calibratedRed: 0.09, green: 0.29, blue: 0.55, alpha: 1.0).cgColor
    ] as CFArray
    let locations: [CGFloat] = [0.0, 0.52, 1.0]
    if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locations) {
        cg.drawLinearGradient(
            gradient,
            start: CGPoint(x: iconRect.minX, y: iconRect.maxY),
            end: CGPoint(x: iconRect.maxX, y: iconRect.minY),
            options: []
        )
    }

    // Subtle top-left radial glow
    let glowColors = [
        NSColor.white.withAlphaComponent(0.24).cgColor,
        NSColor.white.withAlphaComponent(0.0).cgColor
    ] as CFArray
    if let glow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: glowColors, locations: [0.0, 1.0]) {
        cg.drawRadialGradient(
            glow,
            startCenter: CGPoint(x: iconRect.minX + iconRect.width * 0.28, y: iconRect.maxY - iconRect.height * 0.22),
            startRadius: 0,
            endCenter: CGPoint(x: iconRect.minX + iconRect.width * 0.28, y: iconRect.maxY - iconRect.height * 0.22),
            endRadius: iconRect.width * 0.75,
            options: []
        )
    }

    // Inner subtle border highlight
    let borderPath = NSBezierPath(roundedRect: iconRect.insetBy(dx: size * 0.006, dy: size * 0.006), xRadius: cornerRadius * 0.97, yRadius: cornerRadius * 0.97)
    borderPath.lineWidth = max(1.0, size * 0.012)
    NSColor.white.withAlphaComponent(0.22).setStroke()
    borderPath.stroke()

    cg.restoreGState()

    // Subtle activity ring inside the squircle
    let ringInset = iconRect.width * 0.19
    let ringRect = iconRect.insetBy(dx: ringInset, dy: ringInset)
    let ringPath = NSBezierPath(ovalIn: ringRect)
    ringPath.lineWidth = max(1.0, size * 0.028)
    NSColor.white.withAlphaComponent(0.20).setStroke()
    ringPath.stroke()

    // Draw SF Symbol "bolt.fill" centered
    let symbolConfig = NSImage.SymbolConfiguration(pointSize: iconRect.width * 0.44, weight: .bold)
    if let baseSymbol = NSImage(systemSymbolName: "bolt.fill", accessibilityDescription: nil)?.withSymbolConfiguration(symbolConfig) {
        let tinted = NSImage(size: baseSymbol.size)
        tinted.lockFocus()
        NSColor.white.set()
        let symBounds = NSRect(origin: .zero, size: baseSymbol.size)
        baseSymbol.draw(in: symBounds)
        symBounds.fill(using: .sourceAtop)
        tinted.unlockFocus()

        let drawRect = NSRect(
            x: (size - baseSymbol.size.width) / 2.0,
            y: (size - baseSymbol.size.height) / 2.0,
            width: baseSymbol.size.width,
            height: baseSymbol.size.height
        )

        cg.saveGState()
        cg.setShadow(
            offset: CGSize(width: 0, height: -size * 0.012),
            blur: size * 0.03,
            color: NSColor.black.withAlphaComponent(0.25).cgColor
        )
        tinted.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)
        cg.restoreGState()
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

struct IconEntry {
    let filename: String
    let size: String
    let scale: String
    let pixels: Int
}

let entries: [IconEntry] = [
    IconEntry(filename: "icon_16x16.png", size: "16x16", scale: "1x", pixels: 16),
    IconEntry(filename: "icon_16x16@2x.png", size: "16x16", scale: "2x", pixels: 32),
    IconEntry(filename: "icon_32x32.png", size: "32x32", scale: "1x", pixels: 32),
    IconEntry(filename: "icon_32x32@2x.png", size: "32x32", scale: "2x", pixels: 64),
    IconEntry(filename: "icon_128x128.png", size: "128x128", scale: "1x", pixels: 128),
    IconEntry(filename: "icon_128x128@2x.png", size: "128x128", scale: "2x", pixels: 256),
    IconEntry(filename: "icon_256x256.png", size: "256x256", scale: "1x", pixels: 256),
    IconEntry(filename: "icon_256x256@2x.png", size: "256x256", scale: "2x", pixels: 512),
    IconEntry(filename: "icon_512x512.png", size: "512x512", scale: "1x", pixels: 512),
    IconEntry(filename: "icon_512x512@2x.png", size: "512x512", scale: "2x", pixels: 1024)
]

let fm = FileManager.default
let root = URL(fileURLWithPath: fm.currentDirectoryPath)
let appIconSetDir = root.appendingPathComponent("Support/Assets.xcassets/AppIcon.appiconset")
let iconsetDir = root.appendingPathComponent("Support/AppIcon.iconset")

try fm.createDirectory(at: appIconSetDir, withIntermediateDirectories: true)
try fm.createDirectory(at: iconsetDir, withIntermediateDirectories: true)

var imagesJSON: [[String: String]] = []

for entry in entries {
    guard let pngData = renderIcon(pixelSize: entry.pixels) else {
        fatalError("Failed to render icon at \(entry.pixels)px")
    }
    try pngData.write(to: appIconSetDir.appendingPathComponent(entry.filename))
    try pngData.write(to: iconsetDir.appendingPathComponent(entry.filename))
    imagesJSON.append([
        "filename": entry.filename,
        "idiom": "mac",
        "scale": entry.scale,
        "size": entry.size
    ])
}

let contentsDict: [String: Any] = [
    "images": imagesJSON,
    "info": [
        "author": "xcode",
        "version": 1
    ]
]
let jsonData = try JSONSerialization.data(withJSONObject: contentsDict, options: [.prettyPrinted, .sortedKeys])
try jsonData.write(to: appIconSetDir.appendingPathComponent("Contents.json"))
print("Generated iconset and AppIcon.appiconset successfully.")
