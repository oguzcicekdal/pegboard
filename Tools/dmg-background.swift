// DMG penceresinin arka planını çizer: 600×400, soldan sağa ok.
// Kullanım: swift Tools/dmg-background.swift <klasör>   (background.png ve background@2x.png)
import AppKit

let size = NSSize(width: 600, height: 400)
let background = NSColor(srgbRed: 0.96, green: 0.96, blue: 0.95, alpha: 1)
let ink = NSColor(srgbRed: 0.1, green: 0.1, blue: 0.1, alpha: 1)
let yellow = NSColor(srgbRed: 1, green: 0.8, blue: 0, alpha: 1)

func draw() {
    background.setFill()
    NSRect(origin: .zero, size: size).fill()
    // Pano delikleri
    ink.withAlphaComponent(0.06).setFill()
    for x in 0..<20 { for y in 0..<14 {
        NSBezierPath(ovalIn: NSRect(x: 12.5 + Double(x) * 30, y: 2.5 + Double(y) * 30, width: 5, height: 5)).fill()
    } }
    func text(_ s: String, _ font: NSFont, _ alpha: CGFloat, y: CGFloat) {
        let a = NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: ink.withAlphaComponent(alpha)])
        a.draw(at: NSPoint(x: (size.width - a.size().width) / 2, y: y))
    }
    text("Double-click Pegboard to install", .systemFont(ofSize: 20, weight: .semibold), 1, y: 330)
    text("Kurmak için Pegboard'a çift tıkla", .systemFont(ofSize: 15), 0.75, y: 304)
    // Ok: simgelerin orta hizasında (Finder'da y = 200)
    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: 262, y: 200)); arrow.line(to: NSPoint(x: 336, y: 200))
    arrow.move(to: NSPoint(x: 312, y: 224)); arrow.line(to: NSPoint(x: 337, y: 200)); arrow.line(to: NSPoint(x: 312, y: 176))
    arrow.lineWidth = 9; arrow.lineCapStyle = .round; arrow.lineJoinStyle = .round
    yellow.setStroke(); arrow.stroke()
    text("If macOS blocks it: click Done, then System Settings > Privacy & Security > Open Anyway", .systemFont(ofSize: 12), 0.75, y: 62)
    text("macOS engellerse: Bitti'ye bas, sonra Sistem Ayarları > Gizlilik ve Güvenlik > Yine de Aç", .systemFont(ofSize: 12), 0.75, y: 40)
}

let dir = URL(fileURLWithPath: CommandLine.arguments[1])
for scale in [1, 2] {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 600 * scale, pixelsHigh: 400 * scale, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size // 2x dosyada 144 dpi olur
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.current?.flushGraphics()
    try! rep.representation(using: .png, properties: [:])!
        .write(to: dir.appendingPathComponent(scale == 1 ? "background.png" : "background@2x.png"))
}
