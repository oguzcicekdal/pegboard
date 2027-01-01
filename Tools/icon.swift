// Uygulama simgesini çizer: swift Tools/icon.swift <iconset klasörü>
import AppKit

func color(_ hex: Int, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: a)
}
func rounded(_ r: NSRect, _ radius: CGFloat) -> NSBezierPath { NSBezierPath(roundedRect: r, xRadius: radius, yRadius: radius) }
func shadow(_ blur: CGFloat, _ dy: CGFloat, _ a: CGFloat, _ scale: CGFloat) {
    let s = NSShadow()
    s.shadowBlurRadius = blur * scale; s.shadowOffset = NSSize(width: 0, height: -dy * scale); s.shadowColor = color(0, a)
    s.set()
}

/// 1024'lük tuvale göre çizer; gölgeler ölçekten etkilenmediği için `k` ile çarpılır.
func draw(_ k: CGFloat) {
    let board = rounded(NSRect(x: 100, y: 100, width: 824, height: 824), 186)
    NSGraphicsContext.saveGraphicsState()
    shadow(24, 10, 0.3, k); color(0x2F6F73).setFill(); board.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: color(0x4FB3A5), ending: color(0x24596B))!.draw(in: board, angle: -90)

    color(0x123540, 0.55).setFill()
    for x in 0..<5 { for y in 0..<5 {
        NSBezierPath(ovalIn: NSRect(x: 212 + CGFloat(x) * 150 - 25 , y: 212 + CGFloat(y) * 150 - 25, width: 50, height: 50)).fill()
    } }

    // Kart
    NSGraphicsContext.saveGraphicsState()
    let t = NSAffineTransform()
    t.translateX(by: 512, yBy: 700); t.rotate(byDegrees: -5); t.translateX(by: -512, yBy: -700)
    t.concat()
    NSGraphicsContext.saveGraphicsState()
    shadow(36, 16, 0.4, k); color(0xFFFBF2).setFill()
    rounded(NSRect(x: 302, y: 240, width: 420, height: 510), 44).fill()
    NSGraphicsContext.restoreGraphicsState()
    color(0x24596B, 0.85).setFill(); rounded(NSRect(x: 366, y: 528, width: 292, height: 44), 22).fill()
    color(0x24596B, 0.35).setFill()
    rounded(NSRect(x: 366, y: 428, width: 292, height: 44), 22).fill()
    rounded(NSRect(x: 366, y: 328, width: 180, height: 44), 22).fill()
    NSGraphicsContext.restoreGraphicsState()

    // Askı pimi
    let peg = NSBezierPath(ovalIn: NSRect(x: 447, y: 635, width: 130, height: 130))
    NSGraphicsContext.saveGraphicsState()
    shadow(18, 12, 0.4, k); color(0xF2803A).setFill(); peg.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: color(0xFFA95C), ending: color(0xEE6F2D))!.draw(in: peg, angle: -90)
}

let dir = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] { for scale in [1, 2] {
    let px = size * scale
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let k = CGFloat(px) / 1024
    let t = NSAffineTransform(); t.scale(by: k); t.concat()
    draw(k)
    NSGraphicsContext.current?.flushGraphics()
    try! rep.representation(using: .png, properties: [:])!
        .write(to: dir.appendingPathComponent("icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"))
} }
