#!/usr/bin/swift

import AppKit
import Foundation

func generateIcon(size: Int) -> NSImage {
    let img = NSImage(size: NSSize(width: size, height: size))
    img.lockFocus()

    guard let ctx = NSGraphicsContext.current?.cgContext else {
        img.unlockFocus()
        return img
    }

    let s = CGFloat(size)

    // macOS icon grid: content is inset ~10% with transparent background
    let inset = s * 0.1
    let iconSize = s - inset * 2
    let cornerRadius = iconSize * 0.22

    // Clear background (transparent)
    ctx.clear(CGRect(x: 0, y: 0, width: s, height: s))

    let rect = CGRect(x: inset, y: inset, width: iconSize, height: iconSize)
    let path = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

    // Drop shadow behind the icon shape
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.01), blur: s * 0.02,
                  color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.15))
    ctx.addPath(path)
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.fillPath()
    ctx.restoreGState()

    // White-to-light-gray gradient background
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bgColors = [
        CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
        CGColor(red: 0.93, green: 0.93, blue: 0.95, alpha: 1.0),
    ] as CFArray
    if let gradient = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(gradient,
            start: CGPoint(x: s/2, y: inset + iconSize),
            end: CGPoint(x: s/2, y: inset),
            options: [])
    }

    // Subtle border
    ctx.addPath(path)
    ctx.setStrokeColor(CGColor(red: 0.82, green: 0.82, blue: 0.84, alpha: 1.0))
    ctx.setLineWidth(max(iconSize * 0.006, 0.5))
    ctx.strokePath()

    // --- Toggle switch (centered within the icon area) ---
    let cx = inset + iconSize / 2
    let cy = inset + iconSize / 2
    let toggleW = iconSize * 0.54
    let toggleH = iconSize * 0.28
    let toggleX = cx - toggleW / 2
    let toggleY = cy - toggleH / 2

    let toggleRect = CGRect(x: toggleX, y: toggleY, width: toggleW, height: toggleH)
    let toggleRadius = toggleH / 2
    let togglePath = CGPath(roundedRect: toggleRect, cornerWidth: toggleRadius, cornerHeight: toggleRadius, transform: nil)

    // Toggle shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -iconSize * 0.01), blur: iconSize * 0.04,
                  color: CGColor(red: 0.15, green: 0.68, blue: 0.28, alpha: 0.35))
    ctx.addPath(togglePath)
    ctx.setFillColor(CGColor(red: 0.2, green: 0.78, blue: 0.35, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    // Green gradient fill
    ctx.saveGState()
    ctx.addPath(togglePath)
    ctx.clip()
    let greenColors = [
        CGColor(red: 0.25, green: 0.82, blue: 0.42, alpha: 1.0),
        CGColor(red: 0.18, green: 0.70, blue: 0.32, alpha: 1.0),
    ] as CFArray
    if let greenGrad = CGGradient(colorsSpace: colorSpace, colors: greenColors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(greenGrad,
            start: CGPoint(x: toggleX, y: toggleY + toggleH),
            end: CGPoint(x: toggleX, y: toggleY),
            options: [])
    }
    ctx.restoreGState()

    // White knob (right side = on)
    let knobInset = iconSize * 0.028
    let knobDiameter = toggleH - knobInset * 2
    let knobX = toggleX + toggleW - knobDiameter - knobInset
    let knobY = toggleY + knobInset
    let knobRect = CGRect(x: knobX, y: knobY, width: knobDiameter, height: knobDiameter)

    // Knob shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -iconSize * 0.01), blur: iconSize * 0.025,
                  color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.18))
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.fillEllipse(in: knobRect)
    ctx.restoreGState()

    // Knob gradient
    ctx.saveGState()
    ctx.addEllipse(in: knobRect)
    ctx.clip()
    let knobColors = [
        CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
        CGColor(red: 0.95, green: 0.95, blue: 0.96, alpha: 1.0),
    ] as CFArray
    if let knobGrad = CGGradient(colorsSpace: colorSpace, colors: knobColors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(knobGrad,
            start: CGPoint(x: knobX + knobDiameter/2, y: knobY + knobDiameter),
            end: CGPoint(x: knobX + knobDiameter/2, y: knobY),
            options: [])
    }
    ctx.restoreGState()

    ctx.restoreGState()
    img.unlockFocus()
    return img
}

func savePNG(_ image: NSImage, to path: String) {
    guard let tiff = image.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff),
          let png = rep.representation(using: .png, properties: [:]) else { return }
    try? png.write(to: URL(fileURLWithPath: path))
}

let iconsetPath = "/tmp/SwitchboardIcon.iconset"
try? FileManager.default.removeItem(atPath: iconsetPath)
try! FileManager.default.createDirectory(atPath: iconsetPath, withIntermediateDirectories: true)

let sizes: [(String, Int)] = [
    ("icon_16x16", 16),
    ("icon_16x16@2x", 32),
    ("icon_32x32", 32),
    ("icon_32x32@2x", 64),
    ("icon_128x128", 128),
    ("icon_128x128@2x", 256),
    ("icon_256x256", 256),
    ("icon_256x256@2x", 512),
    ("icon_512x512", 512),
    ("icon_512x512@2x", 1024),
]

for (name, size) in sizes {
    let img = generateIcon(size: size)
    savePNG(img, to: "\(iconsetPath)/\(name).png")
}

let outputPath = "/Users/maxswinkels/Developer/Experiments/Hostfile/AppIcon.icns"
let task = Process()
task.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
task.arguments = ["-c", "icns", iconsetPath, "-o", outputPath]
try! task.run()
task.waitUntilExit()

print("Icon generated at \(outputPath)")
