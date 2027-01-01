// README görsellerini çizer: tanıtım GIF'i, ayarlar penceresi, indirme düğmesi (İngilizce ve Türkçe) ve paylaşım kapağı.
// Uygulamanın gerçek arayüzünü örnek verilerle kullanır; gerçek panoya ve geçmişe dokunmaz.
// Kullanım: ./build.sh media
import AppKit
import CryptoKit
import SwiftUI
import UniformTypeIdentifiers

let out = URL(fileURLWithPath: CommandLine.arguments[1])
let paper = NSColor(srgbRed: 0.96, green: 0.96, blue: 0.95, alpha: 1)
let ink = NSColor(srgbRed: 0.1, green: 0.1, blue: 0.1, alpha: 1)
let yellow = NSColor(srgbRed: 1, green: 0.8, blue: 0, alpha: 1)
let link = "https://www.swift.org/documentation/"

func bitmap(_ size: NSSize, scale: CGFloat, _ draw: () -> Void) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high
    draw()
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

func save(_ rep: NSBitmapImageRep, _ name: String) {
    try! rep.representation(using: .png, properties: [:])!.write(to: out.appendingPathComponent(name))
}

func text(_ s: String, _ size: CGFloat, _ weight: NSFont.Weight = .regular, _ color: NSColor = ink) -> NSAttributedString {
    NSAttributedString(string: s, attributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color])
}

func rounded(_ r: NSRect, _ radius: CGFloat, _ color: NSColor, shadow: CGFloat = 0) {
    NSGraphicsContext.saveGraphicsState()
    if shadow > 0 {
        let s = NSShadow()
        s.shadowColor = .black.withAlphaComponent(0.3); s.shadowBlurRadius = shadow
        s.shadowOffset = NSSize(width: 0, height: -shadow / 3); s.set()
    }
    color.setFill()
    NSBezierPath(roundedRect: r, xRadius: radius, yRadius: radius).fill()
    NSGraphicsContext.restoreGraphicsState()
}

func pegboard(_ size: NSSize, _ color: NSColor) {
    color.setFill(); NSRect(origin: .zero, size: size).fill()
    ink.withAlphaComponent(0.07).setFill()
    for x in stride(from: 12.5, to: size.width, by: 30) { for y in stride(from: 12.5, to: size.height, by: 30) {
        NSBezierPath(ovalIn: NSRect(x: x, y: y, width: 5, height: 5)).fill()
    } }
}

// MARK: Geçmiş penceresi

final class Demo {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("pegboard-media-\(UUID().uuidString)")
    let state = PanelState()
    let window: NSWindow
    let host: NSView

    init() {
        try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let picture = bitmap(NSSize(width: 430, height: 140), scale: 1) {
            NSGradient(starting: .systemOrange, ending: .systemPink)!.draw(in: NSRect(x: 0, y: 0, width: 430, height: 140), angle: 90)
            for (color, a, b, c) in [(NSColor.systemIndigo, 0.0, 120.0, 245.0), (.systemPurple, 140, 270, 430)] {
                let p = NSBezierPath()
                p.move(to: NSPoint(x: a, y: 0)); p.line(to: NSPoint(x: b, y: a == 0 ? 96 : 70)); p.line(to: NSPoint(x: c, y: 0))
                color.setFill(); p.fill()
            }
            NSColor.white.withAlphaComponent(0.9).setFill()
            NSBezierPath(ovalIn: NSRect(x: 312, y: 64, width: 48, height: 48)).fill()
        }
        try! picture.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent("picture.png"))
        func clip(_ kind: Clip.Kind, _ text: String, _ app: String, _ minutes: Double, pinned: Bool = false) -> Clip {
            Clip(kind: kind, text: text, imageFile: kind == .image ? "picture.png" : nil, hash: UUID().uuidString,
                 date: Date().addingTimeInterval(-minutes * 60 - 5), app: app, pinned: pinned)
        }
        let notes = L("Notes", "Notlar"), preview = L("Preview", "Önizleme")
        let clips = [
            clip(.text, L("Thanks for your message! I'll get back to you tomorrow.", "Mesajın için teşekkürler! Yarın dönüş yapacağım."), notes, 1500, pinned: true),
            clip(.text, L("See you at 6:30 in front of the library", "6.30'da kütüphanenin önünde görüşürüz"), L("Messages", "Mesajlar"), 2),
            clip(.image, "", preview, 9),
            clip(.text, "git log --oneline --graph", "Terminal", 24),
            clip(.text, link, "Safari", 47),
            clip(.files, L("/Budget.numbers\n/Trip plan.pdf", "/Bütçe.numbers\n/Gezi planı.pdf"), "Finder", 70),
            clip(.text, L("2 cups flour, 1 tsp salt, 300 ml water", "2 bardak un, 1 tatlı kaşığı tuz, 300 ml su"), notes, 190),
        ]
        try! JSONEncoder().encode(clips).write(to: dir.appendingPathComponent("history.json"))
        let store = Store(pasteboard: NSPasteboard(name: .init("pegboard-media")), dir: dir, vault: Vault(key: SymmetricKey(size: .bits256)))
        host = NSHostingView(rootView: HistoryView(store: store, state: state, settings: Settings(), onSettings: {},
                                                   onPin: { _ in }, onDelete: { _ in }, onPick: { _ in }))
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 520, height: 460), styleMask: .borderless, backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
    }

    deinit { try? FileManager.default.removeItem(at: dir) }

    func shot(_ query: String) -> NSImage {
        state.query = query
        RunLoop.main.run(until: Date().addingTimeInterval(0.25))
        host.layoutSubtreeIfNeeded()
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1040, pixelsHigh: 920, bitsPerSample: 8, samplesPerPixel: 4,
                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        rep.size = host.bounds.size
        host.cacheDisplay(in: host.bounds, to: rep)
        let image = NSImage(size: rep.size); image.addRepresentation(rep)
        return image
    }
}

// MARK: GIF

func makeGIF(_ demo: Demo, _ name: String) {
    let size = NSSize(width: 760, height: 590)
    var frames: [(CGImage, Double)] = []

    /// `panel`: geçmiş görüntüsü ve görünürlüğü, `keys`: alttaki tuşlar (basılı olan sarı), `pasted`: bağlantı yapıştırıldı mı.
    func frame(_ seconds: Double, panel: (NSImage, CGFloat)? = nil, keys: [(String, Bool)] = [], caption: String = "",
               pasted: Bool = false, caret: Bool = true) {
        let rep = bitmap(size, scale: 1.5) {
            pegboard(size, paper)
            let doc = NSRect(x: 50, y: 110, width: 660, height: 450)
            rounded(doc, 12, .white, shadow: 18)
            for (i, c) in [NSColor.systemRed, .systemYellow, .systemGreen].enumerated() {
                c.setFill(); NSBezierPath(ovalIn: NSRect(x: 66 + Double(i) * 20, y: 534, width: 12, height: 12)).fill()
            }
            let title = text(L("New Message", "Yeni Mesaj"), 13, .semibold, .darkGray)
            title.draw(at: NSPoint(x: doc.midX - title.size().width / 2, y: 532))
            NSColor(white: 0.9, alpha: 1).setFill(); NSRect(x: 50, y: 520, width: 660, height: 1).fill()
            text(L("Hi Oğuz,", "Merhaba Oğuz,"), 18).draw(at: NSPoint(x: 76, y: 476))
            text(L("Here is the link you asked for:", "İstediğin bağlantı burada:"), 18).draw(at: NSPoint(x: 76, y: 444))
            var x: CGFloat = 76
            if pasted {
                let t = text(link, 18, .regular, .systemBlue)
                rounded(NSRect(x: 72, y: 409, width: t.size().width + 8, height: 27), 5, yellow.withAlphaComponent(0.35))
                t.draw(at: NSPoint(x: 76, y: 412)); x += t.size().width + 2
            }
            if caret { NSColor.systemBlue.setFill(); NSRect(x: x, y: 412, width: 2, height: 22).fill() }
            if let (image, alpha) = panel {
                let r = NSRect(x: 120, y: 105, width: 520, height: 460)
                NSGraphicsContext.current?.cgContext.setAlpha(alpha)
                NSGraphicsContext.current?.cgContext.beginTransparencyLayer(auxiliaryInfo: nil)
                rounded(r, 14, NSColor(white: 0.17, alpha: 1), shadow: 24)
                image.draw(in: r)
                NSGraphicsContext.current?.cgContext.endTransparencyLayer()
                NSGraphicsContext.current?.cgContext.setAlpha(1)
            }
            // Tuşlar
            let label = text(caption, 17, .medium)
            let widths = keys.map { max(46, text($0.0, 20, .medium).size().width + 26) }
            var left = (size.width - widths.reduce(0) { $0 + $1 + 8 } - label.size().width - 8) / 2
            for ((key, down), w) in zip(keys, widths) {
                let y: CGFloat = down ? 29 : 32
                if !down { rounded(NSRect(x: left, y: 29, width: w, height: 46), 9, NSColor(white: 0.72, alpha: 1)) }
                rounded(NSRect(x: left, y: y, width: w, height: 46), 9, down ? yellow : .white)
                let t = text(key, 20, .medium)
                t.draw(at: NSPoint(x: left + (w - t.size().width) / 2, y: y + (46 - t.size().height) / 2))
                left += w + 8
            }
            label.draw(at: NSPoint(x: left + 8, y: 54 - label.size().height / 2))
        }
        frames.append((rep.cgImage!, seconds))
    }

    let open = L("Open history", "Geçmişi aç"), find = L("Search", "Ara"), paste = L("Paste", "Yapıştır")
    let all = demo.shot("")
    frame(0.5); frame(0.4, caret: false); frame(0.4)
    frame(0.3, keys: [("⌘", false), ("⌘", false)], caption: open)
    frame(0.15, keys: [("⌘", true), ("⌘", false)], caption: open)
    frame(0.12, keys: [("⌘", false), ("⌘", false)], caption: open)
    frame(0.15, keys: [("⌘", false), ("⌘", true)], caption: open)
    for a: CGFloat in [0.35, 0.7] { frame(0.04, panel: (all, a), keys: [("⌘", false), ("⌘", false)], caption: open) }
    frame(1.5, panel: (all, 1), keys: [("⌘", false), ("⌘", false)], caption: open)
    let word = Array("swift")
    for i in 1...word.count {
        let result = demo.shot(String(word[..<i]))
        let keys = word.prefix(i).enumerated().map { (String($0.element).uppercased(), $0.offset == i - 1) }
        frame(0.2, panel: (result, 1), keys: keys, caption: find)
        if i == word.count {
            frame(1.1, panel: (result, 1), keys: keys.map { ($0.0, false) }, caption: find)
            frame(0.4, panel: (result, 1), keys: [("↩", false)], caption: paste)
            frame(0.2, panel: (result, 1), keys: [("↩", true)], caption: paste)
            frame(0.04, panel: (result, 0.5), keys: [("↩", false)], caption: paste)
        }
    }
    frame(0.25, keys: [("↩", false)], caption: paste)
    frame(0.9, keys: [("↩", false)], caption: paste, pasted: true)
    for i in 0..<3 { frame(0.5, pasted: true, caret: i % 2 == 1) }

    let d = CGImageDestinationCreateWithURL(out.appendingPathComponent(name) as CFURL, UTType.gif.identifier as CFString, frames.count, nil)!
    CGImageDestinationSetProperties(d, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
    for (image, seconds) in frames {
        CGImageDestinationAddImage(d, image, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFUnclampedDelayTime: seconds,
                                                                            kCGImagePropertyGIFDelayTime: seconds]] as CFDictionary)
    }
    precondition(CGImageDestinationFinalize(d))
    print(name, frames.count, "kare,", String(format: "%.1f sn", frames.reduce(0) { $0 + $1.1 }))
}

// MARK: Düğme ve kapak

func makeButton(_ title: String, _ name: String) {
    let t = text(title, 20, .semibold)
    let size = NSSize(width: ceil(t.size().width) + 84, height: 56)
    save(bitmap(size, scale: 2) {
        rounded(NSRect(origin: .zero, size: size), 14, yellow)
        let a = NSBezierPath()
        a.move(to: NSPoint(x: 37, y: 38)); a.line(to: NSPoint(x: 37, y: 22))
        a.move(to: NSPoint(x: 30, y: 28)); a.line(to: NSPoint(x: 37, y: 21)); a.line(to: NSPoint(x: 44, y: 28))
        a.move(to: NSPoint(x: 29, y: 16)); a.line(to: NSPoint(x: 45, y: 16))
        a.lineWidth = 2.6; a.lineCapStyle = .round; a.lineJoinStyle = .round
        ink.setStroke(); a.stroke()
        t.draw(at: NSPoint(x: 58, y: (size.height - t.size().height) / 2))
    }, name)
}

func makeCover(_ demo: Demo) {
    let size = NSSize(width: 1280, height: 640)
    let panel = demo.shot("")
    save(bitmap(size, scale: 1) {
        pegboard(size, paper)
        NSImage(contentsOf: out.appendingPathComponent("icon.png"))!.draw(in: NSRect(x: 64, y: 424, width: 128, height: 128))
        text("Pegboard", 76, .bold).draw(at: NSPoint(x: 72, y: 318))
        text("Clipboard history for macOS", 32, .medium).draw(at: NSPoint(x: 76, y: 262))
        text("Free and open source", 24).draw(at: NSPoint(x: 76, y: 196))
        text("Private and offline", 24).draw(at: NSPoint(x: 76, y: 160))
        let r = NSRect(x: 636, y: 66, width: 574, height: 508)
        rounded(r, 15, NSColor(white: 0.17, alpha: 1), shadow: 30)
        panel.draw(in: r)
    }, "social-preview.png")
}

/// macOS'un ilk açılış engelini geçme adımları; tıklanacak düğmeler sarı.
func makeOpenAnyway(_ name: String) {
    let size = NSSize(width: 760, height: 300)
    save(bitmap(size, scale: 2) {
        pegboard(size, paper)
        func centered(_ t: NSAttributedString, _ r: NSRect) {
            t.draw(at: NSPoint(x: r.midX - t.size().width / 2, y: r.midY - t.size().height / 2))
        }
        func button(_ s: String, _ r: NSRect, _ on: Bool) {
            rounded(r, r.height / 2, on ? yellow : NSColor(white: 0.9, alpha: 1))
            centered(text(s, 14, on ? .semibold : .regular, on ? ink : .gray), r)
        }
        func number(_ n: String, _ x: CGFloat, _ label: String) {
            let r = NSRect(x: x, y: 250, width: 26, height: 26)
            rounded(r, 13, ink); centered(text(n, 14, .bold, .white), r)
            text(label, 15, .semibold).draw(at: NSPoint(x: x + 34, y: 254))
        }
        number("1", 36, L("Click Done", "Bitti'ye bas"))
        number("2", 336, L("System Settings > Privacy & Security", "Sistem Ayarları > Gizlilik ve Güvenlik"))
        rounded(NSRect(x: 36, y: 34, width: 260, height: 200), 18, .white, shadow: 14)
        centered(text(L("“Pegboard” Not Opened", "“Pegboard” Açılmadı"), 15, .semibold), NSRect(x: 36, y: 170, width: 260, height: 40))
        button(L("Move to Trash", "Çöp Sepeti'ne Taşı"), NSRect(x: 56, y: 104, width: 220, height: 36), false)
        button(L("Done", "Bitti"), NSRect(x: 56, y: 58, width: 220, height: 36), true)
        rounded(NSRect(x: 336, y: 34, width: 388, height: 200), 18, .white, shadow: 14)
        text(L("Security", "Güvenlik"), 15, .semibold).draw(at: NSPoint(x: 358, y: 192))
        text(L("Scroll to the bottom of the page", "Sayfanın en altına kaydır"), 13, .regular, .gray).draw(at: NSPoint(x: 358, y: 168))
        rounded(NSRect(x: 352, y: 74, width: 356, height: 66), 12, NSColor(white: 0.95, alpha: 1))
        text(L("“Pegboard” was blocked", "“Pegboard” engellendi"), 14).draw(at: NSPoint(x: 368, y: 98))
        button(L("Open Anyway", "Yine de Aç"), NSRect(x: 568, y: 90, width: 126, height: 34), true)
    }, name)
}

func makeSettings(_ name: String) {
    let defaults = UserDefaults(suiteName: "pegboard-media")!
    let size = NSSize(width: 440, height: 690)
    let host = NSHostingView(rootView: SettingsView(settings: Settings(defaults: defaults))
        .background(Color(nsColor: .windowBackgroundColor)).clipShape(RoundedRectangle(cornerRadius: 14)))
    let w = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
    w.appearance = NSAppearance(named: .darkAqua)
    w.isOpaque = false; w.backgroundColor = .clear
    w.contentView = host
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 880, pixelsHigh: 1380, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size
    host.cacheDisplay(in: host.bounds, to: rep)
    save(rep, name)
}

_ = NSApplication.shared
NSApp.setActivationPolicy(.prohibited)
for language in Language.allCases {
    Language.current = language
    let suffix = language == .en ? "" : "-\(language.rawValue)"
    makeButton(L("Download for macOS", "macOS için indir"), "download\(suffix).png")
    makeOpenAnyway("open-anyway\(suffix).png")
    let demo = Demo()
    // Settings() kayıtlı dili yükler.
    Language.current = language
    makeGIF(demo, "demo\(suffix).gif")
    if language == .en { makeCover(demo); makeSettings("settings.png") }
}
