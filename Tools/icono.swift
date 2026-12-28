// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import AppKit

// ES: Dibuja el ícono y guarda los tamaños de un .iconset. Uso: icono <carpeta>
// EN: Draws the icon and saves the sizes of an .iconset. Usage: icono <folder>
func draw(_ size: CGFloat) {
    let context = NSGraphicsContext.current!.cgContext
    context.scaleBy(x: size / 1024, y: size / 1024)

    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    let dark = NSColor(srgbRed: 0.28, green: 0.16, blue: 0.71, alpha: 1)
    NSGradient(starting: NSColor(srgbRed: 0.53, green: 0.36, blue: 0.96, alpha: 1), ending: dark)!
        .draw(in: tile, angle: -90)

    // ES: Conector del pendrive / EN: USB stick plug
    NSColor(srgbRed: 0.88, green: 0.84, blue: 0.98, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: 377, y: 610, width: 270, height: 250), xRadius: 24, yRadius: 24).fill()
    dark.setFill()
    for x in [432.0, 536.0] {
        NSBezierPath(roundedRect: NSRect(x: x, y: 722, width: 56, height: 70), xRadius: 8, yRadius: 8).fill()
    }

    // ES: Cuerpo / EN: Body
    NSColor.white.setFill()
    NSBezierPath(roundedRect: NSRect(x: 297, y: 164, width: 430, height: 486), xRadius: 88, yRadius: 88).fill()

    // ES: Ojo cerrado / EN: Closed eye
    let eye = NSBezierPath()
    eye.move(to: NSPoint(x: 376, y: 462))
    eye.curve(to: NSPoint(x: 648, y: 462), controlPoint1: NSPoint(x: 442, y: 344), controlPoint2: NSPoint(x: 582, y: 344))
    for (start, end) in [((402, 402), (362, 346)), ((512, 372), (512, 300)), ((622, 402), (662, 346))] {
        eye.move(to: NSPoint(x: start.0, y: start.1))
        eye.line(to: NSPoint(x: end.0, y: end.1))
    }
    eye.lineWidth = 46
    eye.lineCapStyle = .round
    NSColor(srgbRed: 0.36, green: 0.22, blue: 0.81, alpha: 1).setStroke()
    eye.stroke()
}

let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let image = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
        draw(CGFloat(pixels))
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try image.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name))
    }
}
