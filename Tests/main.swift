// Gerçek panoya dokunmaz: ayrı adlı bir pano ve geçici klasör kullanır.
import AppKit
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
let s = Store(pasteboard: pb, dir: dir)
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
let again = Store(pasteboard: pb, dir: dir)
check(again.clips == s.clips, "geçmiş diskten geri yüklenir")
let perm = try! FileManager.default.attributesOfItem(atPath: dir.appendingPathComponent("history.json").path)[.posixPermissions] as! Int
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
    let h = NSHostingView(rootView: SettingsView(settings: st).background(Color(nsColor: .windowBackgroundColor)))
    let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 440, height: 660), styleMask: .borderless, backing: .buffered, defer: false)
    w.contentView = h
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    let r = h.bitmapImageRepForCachingDisplay(in: h.bounds)!
    h.cacheDisplay(in: h.bounds, to: r)
    try! r.representation(using: .png, properties: [:])!.write(to: tmp.appendingPathComponent(name))
}
_ = NSApplication.shared
shot("settings-tr.png")
st.setLanguage(.en)
shot("settings-en.png")
ud.removePersistentDomain(forName: suite)

// Arayüz görüntüsü
_ = NSApplication.shared
let host = NSHostingView(rootView: HistoryView(store: s, state: PanelState(), settings: st, onSettings: {}, onPin: { _ in }, onDelete: { _ in }) { _ in }.background(Color(nsColor: .windowBackgroundColor)))
let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 520, height: 460), styleMask: .borderless, backing: .buffered, defer: false)
w.contentView = host
RunLoop.main.run(until: Date().addingTimeInterval(0.5))
let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
host.cacheDisplay(in: host.bounds, to: rep)
try! rep.representation(using: .png, properties: [:])!.write(to: tmp.appendingPathComponent("ui.png"))

for i in 0..<310 { put("öğe \(i)"); s.poll() }
check(s.clips.filter { !$0.pinned }.count == s.maxItems && s.clips[0].pinned, "sınır uygulanır, sabitlenen korunur")
check(s.excess(over: 30) == 270, "silinecek öğe sayısı")
s.setLimit(30)
check(s.clips.count == 31 && s.clips[0].pinned && s.clips[1].text == "öğe 309", "sınır 30: en yeniler ve sabitlenen kalır")
let one = s.clips[5]; s.delete(one)
check(s.clips.count == 30 && !s.clips.contains(one) && Store(pasteboard: pb, dir: dir).clips == s.clips, "tek öğe silinir, diskten de")
s.clearUnpinned()
let pngs = try! FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.hasSuffix(".png") }
check(s.clips.count == 1 && pngs.isEmpty, "temizleme görsel dosyalarını da siler")
try! Data("bozuk".utf8).write(to: dir.appendingPathComponent("history.json"))
let broken = Store(pasteboard: pb, dir: dir)
check(broken.clips.isEmpty && (try! FileManager.default.contentsOfDirectory(atPath: dir.path)).contains { $0.hasPrefix("history-corrupt") }, "bozuk dosya yedeklenir")
pb.releaseGlobally()
print(failed == 0 ? "HEPSİ GEÇTİ" : "\(failed) HATA"); exit(failed == 0 ? 0 : 1)
