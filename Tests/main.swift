// Gerçek panoya dokunmaz: ayrı adlı bir pano ve geçici klasör kullanır.
import AppKit
import CryptoKit
import SwiftUI

let tmp = URL(fileURLWithPath: CommandLine.arguments[1])
let dir = tmp.appendingPathComponent("store-\(UUID().uuidString)")
let pb = NSPasteboard(name: .init("pano-test-\(UUID().uuidString)"))
var failed = 0
func check(_ ok: Bool, _ name: String) { print(ok ? "ok   " : "FAIL ", name); if !ok { failed += 1 } }
func put(_ s: String, _ extra: String? = nil) {
    pb.clearContents(); pb.setString(s, forType: .string)
    if let extra { pb.setString("", forType: .init(extra)) }
}
// Gerçek Anahtar Zinciri'ne dokunmaz.
let vault = Vault(key: SymmetricKey(size: .bits256))
let s = Store(pasteboard: pb, dir: dir, vault: vault)
put("merhaba dünya"); s.poll()
put("https://example.com/İstanbul"); s.poll()
check(s.clips.map(\.text) == ["https://example.com/İstanbul", "merhaba dünya"], "metin yakalanır, yeni üstte")
put("merhaba dünya"); s.poll()
check(s.clips.count == 2 && s.clips[0].text == "merhaba dünya", "tekrar eden öğe üste taşınır")
put("gizli-parola", "org.nspasteboard.ConcealedType"); s.poll()
check(s.clips.count == 2, "parola yöneticisi içeriği kaydedilmez")
s.ignoredApps = ["com.example.bank"]
let realFront = s.frontmost
s.frontmost = { ("Bank", "com.example.bank") }; put("hesap no"); s.poll()
s.frontmost = { ("Notes", "com.apple.Notes") }
pb.clearContents(); pb.setString("iban", forType: .string)
pb.setString("com.example.bank", forType: .init("org.nspasteboard.source")); s.poll()
check(s.clips.count == 2, "seçilen uygulamadan kaydedilmez")
s.frontmost = realFront
s.paused = true; put("duraklatılmış"); s.poll(); s.paused = false; s.poll()
check(s.clips.count == 2, "duraklatınca kaydetmez")
for q in ["istanbul", "ISTANBUL", "İSTANBUL", "ıstanbul", "DUNYA", "dünya"] { check(s.search(q).count == 1, "arama: \(q)") }

let img = NSImage(size: NSSize(width: 160, height: 60), flipped: false) { r in
    NSGradient(starting: .systemTeal, ending: .systemIndigo)!.draw(in: r, angle: 0); return true }
pb.clearContents(); pb.setData(img.tiffRepresentation!, forType: .tiff); s.poll()
let ic = s.clips[0]
check(ic.kind == .image && s.thumbnail(ic) != nil, "görsel yakalanır")
pb.clearContents(); pb.writeObjects([NSURL(fileURLWithPath: "/etc/hosts"), NSURL(fileURLWithPath: "/etc/shells")]); s.poll()
check(s.clips[0].kind == .files && s.clips[0].text == "/etc/hosts\n/etc/shells", "dosyalar yakalanır")

check(s.copy(ic) && pb.data(forType: .png) != nil, "görsel geri kopyalanır")
let n = s.clips.count; s.poll()
check(s.clips.count == n, "kendi yazdığımızı yeniden yakalamaz")
let fc = s.clips.first { $0.kind == .files }!
s.copy(fc)
check((pb.readObjects(forClasses: [NSURL.self]) as? [URL])?.count == 2, "dosyalar geri kopyalanır")

s.togglePin(s.clips.first { $0.text == "merhaba dünya" }!)
check(s.clips[0].text == "merhaba dünya", "sabitlenen en üstte")
let again = Store(pasteboard: pb, dir: dir, vault: vault)
check(again.clips == s.clips, "geçmiş diskten geri yüklenir")
let perm = try! FileManager.default.attributesOfItem(atPath: dir.appendingPathComponent("history.enc").path)[.posixPermissions] as! Int
check(perm == 0o600, "geçmiş dosyası yalnızca kullanıcıya açık")

// Çift ⌘: (değiştiriciler, zaman, etkinlik sayacı)
func taps(_ ev: [(NSEvent.ModifierFlags, Double, UInt32)]) -> Int {
    var d = DoubleTap(); return ev.filter { d.feed($0.0, time: $0.1, activity: $0.2) }.count }
let C: NSEvent.ModifierFlags = .command
check(taps([(C, 0, 0), ([], 0.1, 0), (C, 0.2, 0), ([], 0.3, 0)]) == 1, "çift ⌘ açar")
check(taps([(C, 0, 0), ([], 0.1, 0)]) == 0, "tek ⌘ açmaz")
check(taps([(C, 0, 0), ([], 0.1, 0), (C, 0.9, 0), ([], 1, 0)]) == 0, "yavaş iki basış açmaz")
check(taps([(C, 0, 0), ([], 0.1, 1), (C, 0.2, 1), ([], 0.3, 2)]) == 0, "hızlı ⌘C ⌘V açmaz")
check(taps([(C, 0, 0), ([], 0.1, 0), (C, 0.2, 0), ([], 0.3, 1)]) == 0, "⌘ sonra ⌘V açmaz")
check(taps([(C, 0, 0), ([], 0.1, 0), (C, 0.2, 0), ([C, .shift], 0.22, 0), (C, 0.25, 0), ([], 0.3, 0)]) == 0, "⇧⌘ açmaz")
check(taps([(C, 0, 0), ([], 0.1, 0), (C, 0.2, 0), ([], 1.2, 0)]) == 0, "uzun basış açmaz")

var off = DoubleTap(); off.key = nil
check(![0, 0.1, 0.2, 0.3].enumerated().contains { off.feed($0.offset % 2 == 0 ? C : [], time: $0.element, activity: 0) }, "kapalıyken çift ⌘ açmaz")
var opt = DoubleTap(); opt.key = .option
check([0, 0.1, 0.2, 0.3].enumerated().filter { opt.feed($0.offset % 2 == 0 ? .option : [], time: $0.element, activity: 0) }.count == 1, "çift ⌥ seçilebilir")

// Ayarlar: gerçek tercihlere ve sistem kısayollarına dokunmaz.
let suite = "pano-test-\(UUID().uuidString)"
let ud = UserDefaults(suiteName: suite)!
let st = Settings(defaults: ud)
var registered: Shortcut?; var taken = false
st.applyHotKey = { if $0 != nil && taken { return false }; registered = $0; return true }
st.start()
check(registered == st.config.hotKey && st.config.hotKey?.label == "⌃⌘V", "varsayılan genel kısayol ⌃⌘V")
let f5 = Shortcut(96, [.control, .option])
check(f5.label == "⌃⌥F5", "kısayol etiketi")
st.beginRecording(.hotKey)
check(registered == nil, "kayıt sırasında genel kısayol askıda")
st.record(Shortcut(96, [])); check(st.recording == .hotKey && st.message != nil, "değiştiricisiz kısayol reddedilir")
st.record(Shortcut(Keys.code(for: "c")!, .command)); check(st.recording == .hotKey, "⌘C reddedilir")
st.record(st.config.pin); check(st.recording == .hotKey, "kullanılan kısayol reddedilir")
st.record(Shortcut(18, .command)); check(st.recording == .hotKey, "⌘1 hızlı seçimle çakışır")
taken = true; st.record(f5); check(st.recording == .hotKey && st.config.hotKey != f5, "başka uygulamanın kısayolu reddedilir")
taken = false; st.record(f5); check(st.recording == nil && registered == f5, "yeni genel kısayol uygulanır")
st.beginRecording(.pin); st.record(Shortcut(53, []))
check(st.recording == nil && registered == f5, "Esc vazgeçer, genel kısayol geri gelir")
st.beginRecording(.delete); st.record(Shortcut(18, .option)); st.setQuick(.option)
check(st.config.quick == .command && st.message != nil, "hızlı seçim çakışması reddedilir")
st.setDoubleTap(nil)
check(Settings(defaults: ud).config == st.config, "ayarlar kaydedilip geri yüklenir")
st.clearHotKey(); check(registered == nil && Settings(defaults: ud).config.hotKey == nil, "genel kısayol kaldırılır")
st.reset(); check(st.config == Settings.Config() && registered == st.config.hotKey, "varsayılana döner")
st.applyLimit = { _ in false }; st.setLimit(30)
check(st.limit == 300, "vazgeçilince sınır değişmez")
st.applyLimit = { _ in true }; st.setLimit(30)
check(Settings(defaults: ud).limit == 30, "geçmiş sınırı kaydedilir")
st.setIgnored("com.apple.Notes", true); st.setIgnored("com.apple.Notes", true); st.setIgnored("x", true); st.setIgnored("x", false)
check(Settings(defaults: ud).ignoredApps == ["com.apple.Notes"], "kaydedilmeyecek uygulamalar saklanır")
st.setLanguage(.tr)
check(Settings(defaults: ud).language == .tr && L("a", "b") == "b", "dil kaydedilir ve uygulanır")
func shot(_ name: String) {
    let h = NSHostingView(rootView: SettingsView(settings: st, access: Access()).background(Color(nsColor: .windowBackgroundColor)))
    let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 440, height: 740), styleMask: .borderless, backing: .buffered, defer: false)
    w.contentView = h
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    let r = h.bitmapImageRepForCachingDisplay(in: h.bounds)!
    h.cacheDisplay(in: h.bounds, to: r)
    try! r.representation(using: .png, properties: [:])!.write(to: tmp.appendingPathComponent(name))
}
_ = NSApplication.shared
shot("settings-tr.png")
func welcome(_ name: String, _ page: Access.Page, _ trusted: Bool) {
    let a = Access(); a.page = page; a.trusted = trusted
    let h = NSHostingView(rootView: WelcomeView(access: a, settings: st, onOpen: {}, onAllow: {}, onClose: {}).background(Color(nsColor: .windowBackgroundColor)))
    let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 380, height: 420), styleMask: .borderless, backing: .buffered, defer: false)
    w.contentView = h
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    let r = h.bitmapImageRepForCachingDisplay(in: h.bounds)!
    h.cacheDisplay(in: h.bounds, to: r)
    try! r.representation(using: .png, properties: [:])!.write(to: tmp.appendingPathComponent(name))
}
welcome("welcome-tr.png", .welcome, false)
st.setLanguage(.en)
shot("settings-en.png")
welcome("welcome-en.png", .welcome, false)
welcome("autopaste-en.png", .autoPaste, false)
welcome("autopaste-on.png", .autoPaste, true)

// Arayüz görüntüsü
_ = NSApplication.shared
let host = NSHostingView(rootView: HistoryView(store: s, state: PanelState(), settings: st, access: Access(), onAutoPaste: {}, onSettings: {}, onPin: { _ in }, onDelete: { _ in }) { _ in }.background(Color(nsColor: .windowBackgroundColor)))
let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 520, height: 460), styleMask: .borderless, backing: .buffered, defer: false)
w.contentView = host
RunLoop.main.run(until: Date().addingTimeInterval(0.5))
let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
host.cacheDisplay(in: host.bounds, to: rep)
try! rep.representation(using: .png, properties: [:])!.write(to: tmp.appendingPathComponent("ui.png"))
st.setLanguage(.tr)
RunLoop.main.run(until: Date().addingTimeInterval(0.3))
host.cacheDisplay(in: host.bounds, to: rep)
try! rep.representation(using: .png, properties: [:])!.write(to: tmp.appendingPathComponent("ui-tr.png"))
st.setLanguage(.en)
ud.removePersistentDomain(forName: suite)

for i in 0..<310 { put("öğe \(i)"); s.poll() }
check(s.clips.filter { !$0.pinned }.count == s.maxItems && s.clips[0].pinned, "sınır uygulanır, sabitlenen korunur")
check(s.excess(items: 30) == 270, "silinecek öğe sayısı")
s.setLimits(items: 30)
check(s.clips.count == 31 && s.clips[0].pinned && s.clips[1].text == "öğe 309", "sınır 30: en yeniler ve sabitlenen kalır")
let one = s.clips[5]; s.delete(one)
check(s.clips.count == 30 && !s.clips.contains(one) && Store(pasteboard: pb, dir: dir, vault: vault).clips == s.clips, "tek öğe silinir, diskten de")
s.clearUnpinned()
let images = try! FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.hasSuffix(".img") }
check(s.clips.count == 1 && images.isEmpty, "temizleme görsel dosyalarını da siler")
try! Data("bozuk".utf8).write(to: dir.appendingPathComponent("history.enc"))
let broken = Store(pasteboard: pb, dir: dir, vault: vault)
check(broken.clips.isEmpty && (try! FileManager.default.contentsOfDirectory(atPath: dir.path)).contains { $0.hasPrefix("history-corrupt") }, "bozuk dosya yedeklenir")
broken.deleteAll()
check(!names(dir).contains { $0.hasPrefix("history-corrupt") }, "tümünü silme yedekleri de siler")

// Şifreleme
func names(_ d: URL) -> [String] { try! FileManager.default.contentsOfDirectory(atPath: d.path) }
func fresh() -> URL { tmp.appendingPathComponent("store-\(UUID().uuidString)") }
func putImage(_ side: Int) -> Int {
    let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                             isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    for i in 0..<r.bytesPerPlane { r.bitmapData![i] = .random(in: 0...255) }
    let png = r.representation(using: .png, properties: [:])!
    pb.clearContents(); pb.setData(png, forType: .png); return png.count
}
let ed = fresh(), es = Store(pasteboard: pb, dir: ed, vault: vault)
put("çok-gizli-metin"); es.poll(); _ = putImage(40); es.poll()
let raw = names(ed).map { try! Data(contentsOf: ed.appendingPathComponent($0)) }
check(raw.count == 2 && !raw.contains { $0.range(of: Data("gizli".utf8)) != nil || $0.starts(with: [0x89, 0x50, 0x4E, 0x47]) },
      "diskteki metin ve görsel şifreli")
let before = names(ed).sorted()
let locked = Store(pasteboard: pb, dir: ed, vault: nil)
put("yalnız bellekte"); locked.poll(); locked.deleteAll()
check(!locked.savesToDisk && names(ed).sorted() == before && Store(pasteboard: pb, dir: ed, vault: vault).clips == es.clips,
      "anahtar yoksa kayıtlı geçmişe dokunulmaz")
let wrong = Store(pasteboard: pb, dir: ed, vault: Vault(key: SymmetricKey(size: .bits256)))
check(wrong.clips.isEmpty && names(ed).contains { $0.hasPrefix("history-corrupt") }, "yanlış anahtarla açılmaz, dosya kenara alınır")

// 1.1.0'ın şifresiz geçmişinden geçiş
let md = fresh(); try! FileManager.default.createDirectory(at: md, withIntermediateDirectories: true)
_ = putImage(20); let oldPNG = pb.data(forType: .png)!
try! oldPNG.write(to: md.appendingPathComponent("abc.png"))
try! Data("""
[{"id":"\(UUID().uuidString)","kind":"text","text":"eski metin","hash":"h1","date":2,"pinned":true},
 {"id":"\(UUID().uuidString)","kind":"image","text":"","imageFile":"abc.png","hash":"abc","date":1,"pinned":false}]
""".utf8).write(to: md.appendingPathComponent("history.json"))
let ms = Store(pasteboard: pb, dir: md, vault: vault)
check(ms.clips.map(\.hash) == ["h1", "abc"] && ms.clips[0].pinned && ms.clips[1].imageBytes == oldPNG.count, "eski geçmiş taşınır")
check(!names(md).contains { $0.hasSuffix(".json") || $0.hasSuffix(".png") }, "şifresiz dosyalar silinir")
check(Store(pasteboard: pb, dir: md, vault: vault).clips == ms.clips && ms.copy(ms.clips[1]) && pb.data(forType: .png) == oldPNG, "taşınan görsel açılır")
ms.deleteAll()
check(ms.clips.isEmpty && names(md) == ["history.enc"], "tümünü silme sabitlenenleri ve görselleri de siler")

// Boyut sınırı
let bs = Store(pasteboard: pb, dir: fresh(), vault: vault)
let size = putImage(60); bs.poll(); bs.togglePin(bs.clips[0])
for _ in 0..<4 { _ = putImage(60); bs.poll() }
let limit = size * 5 / 2
check(bs.excess(bytes: limit) == 2, "boyut sınırını aşan öğeler sayılır")
let newest = bs.clips[1]; bs.setLimits(bytes: limit)
check(bs.clips.count == 3 && bs.clips[0].pinned && bs.clips[1] == newest && bs.usedBytes <= limit, "boyut sınırı en eskileri siler, sabitlenen kalır")
bs.setLimits(bytes: 1)
check(bs.clips.count == 2 && bs.clips[1] == newest, "en yeni öğe sınırdan büyük olsa da kalır")
let ud2 = UserDefaults(suiteName: suite)!
let sz = Settings(defaults: ud2); sz.fitSize(to: 700_000_000)
check(sz.sizeMB == 1000 && Settings(defaults: ud2).sizeMB == 1000, "ilk boyut sınırı eldeki geçmişi silmez")
sz.setSize(100); sz.fitSize(to: 700_000_000)
check(Settings(defaults: ud2).sizeMB == 100, "seçilen boyut sınırı korunur")
sz.paused = true
check(Settings(defaults: ud2).paused, "duraklatma kalıcıdır")
ud2.removePersistentDomain(forName: suite)

check(Keys.canPaste(into: 5, frontmost: 5) && !Keys.canPaste(into: 5, frontmost: 6) && !Keys.canPaste(into: nil, frontmost: nil),
      "odak değiştiyse yapıştırılmaz")

// Kurulum: geçici klasörlerde, gerçek Uygulamalar klasörüne dokunmaz.
let box = fresh(), fm = FileManager.default
func makeApp(_ folder: String, _ version: String) -> URL {
    let app = box.appendingPathComponent("\(folder)/Pegboard.app"), c = app.appendingPathComponent("Contents")
    try! fm.createDirectory(at: c, withIntermediateDirectories: true)
    try! Data(version.utf8).write(to: c.appendingPathComponent("v"))
    for p in [app.path, c.appendingPathComponent("v").path] { setxattr(p, "com.apple.quarantine", "0081;x", 6, 0, 0) }
    return app
}
func version(_ app: URL) -> String? { try? String(contentsOf: app.appendingPathComponent("Contents/v"), encoding: .utf8) }
func quarantined(_ p: String) -> Bool { getxattr(p, "com.apple.quarantine", nil, 0, 0, 0) >= 0 }
let v2 = makeApp("disk", "2"), sys = box.appendingPathComponent("sys"), usr = box.appendingPathComponent("usr")
try! fm.createDirectory(at: sys, withIntermediateDirectories: true)
let goal = Installer.destination(system: sys, user: usr)
check(goal.path == sys.path + "/Pegboard.app", "kurulum yeri Uygulamalar klasörü")
try! Installer.install(v2, to: goal)
check(version(goal) == "2" && version(v2) == "2" && quarantined(v2.path) && !quarantined(goal.path) && !quarantined(goal.path + "/Contents/v"), "kurar, kopya yeniden onay istemez")
let old = makeApp("usr", "1"); try! fm.removeItem(at: goal)
check(Installer.destination(system: sys, user: usr).path == old.path, "önceki kurulumun yeri kullanılır")
try! Installer.install(v2, to: old)
check(version(old) == "2" && (try! fm.contentsOfDirectory(atPath: usr.path)) == ["Pegboard.app"], "eski sürümün yerine geçer")
check((try? Installer.install(box.appendingPathComponent("yok.app"), to: old)) == nil && version(old) == "2", "kopyalanamazsa eski sürüm kalır")
check(!Installer.needed(v2), "diskten açılmadıysa kurulum sorulmaz")
pb.releaseGlobally()
print(failed == 0 ? "HEPSİ GEÇTİ" : "\(failed) HATA"); exit(failed == 0 ? 0 : 1)
