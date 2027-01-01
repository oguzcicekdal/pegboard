// Uygulama simgesini çizer: pano deliklerine takılı pimlerden oluşan bir P.
// Kullanım: swift Tools/icon.swift <iconset klasörü>
import AppKit

let background = NSColor(srgbRed: 1, green: 0.8, blue: 0, alpha: 1)
let peg = NSColor(srgbRed: 0.1, green: 0.1, blue: 0.1, alpha: 1)
let rows = ["###", "#.#", "###", "#..", "#.."]

/// 1024'lük tuvale göre çizer.
func draw() {
    background.setFill()
    NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186).fill()
    for (y, row) in rows.enumerated() { for (x, c) in row.enumerated() {
        let d: CGFloat = c == "#" ? 104 : 44
        peg.withAlphaComponent(c == "#" ? 1 : 0.25).setFill()
        NSBezierPath(ovalIn: NSRect(x: 512 + CGFloat(x - 1) * 130 - d / 2, y: 512 + CGFloat(2 - y) * 130 - d / 2,
                                    width: d, height: d)).fill()
    } }
}

let dir = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] { for scale in [1, 2] {
    let px = size * scale
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let t = NSAffineTransform(); t.scale(by: CGFloat(px) / 1024); t.concat()
    draw()
    NSGraphicsContext.current?.flushGraphics()
    try! rep.representation(using: .png, properties: [:])!
        .write(to: dir.appendingPathComponent("icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"))
} }
