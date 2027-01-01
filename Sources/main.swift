import AppKit
import ServiceManagement
import SwiftUI

final class KeyPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    let store = Store(dir: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Pegboard"), vault: .fromKeychain())
    let state = PanelState()
    let settings = Settings()
    let access = Access()
    var settingsWindow: NSWindow?
    var welcomeWindow: NSWindow?
    var status: NSStatusItem!
    var panel: KeyPanel!
    var doubleTap = DoubleTap()
    var globalMonitor: Any?
    var pollTimer: Timer?
    var polledFlags: NSEvent.ModifierFlags = []
    /// Geçmiş açıldığında önde olan uygulama; yapıştırma yalnızca ona yapılır.
    var target: pid_t?

    func applicationDidFinishLaunching(_ n: Notification) {
        makePanel()
        makeEditMenu()
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        status.button?.image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "Pegboard")
        let menu = NSMenu()
        menu.delegate = self
        status.menu = menu
        store.paused = settings.paused
        status.button?.appearsDisabled = store.paused
        Keys.onHotKey { [weak self] in self?.toggle() }
        settings.applyHotKey = Keys.setHotKey
        settings.onLanguageChange = { [weak self] in self?.updateTitles() }
        settings.fitSize(to: store.usedBytes)
        store.maxItems = settings.limit
        store.maxBytes = settings.sizeMB * 1_000_000
        store.ignoredApps = Set(settings.ignoredApps)
        settings.onIgnoredAppsChange = { [weak self] in
            guard let self else { return }
            self.store.ignoredApps = Set(self.settings.ignoredApps)
        }
        settings.applyLimit = { [weak self] in self?.applyLimits(items: $0) ?? false }
        settings.applySize = { [weak self] in self?.applyLimits(bytes: $0 * 1_000_000) ?? false }
        settings.start()
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self else { return e }
            if self.settings.recording != nil { self.settings.record(Shortcut(e)); return nil }
            guard self.panel.isKeyWindow else { return e }
            return self.handle(e) ? nil : e
        }
        NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] e in
            self?.flagsChanged(e)
            return e
        }
        watchCommandKey()
        store.start()
        if CommandLine.arguments.contains(Installer.launchArgument) { Installer.ejectDisks() }
        if !store.savesToDisk { warnNotSaving() }
    }

    func warnNotSaving() {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = L("History can't be saved", "Geçmiş kaydedilemiyor")
        a.informativeText = L("Pegboard couldn't encrypt your history with its key in Keychain. Until you reopen the app, new text and files are kept only in memory, and images aren't kept. Your saved history hasn't been changed. To try again, quit Pegboard, open it and allow Keychain access.",
                              "Pegboard, geçmişini Anahtar Zinciri'ndeki anahtarıyla şifreleyemedi. Uygulamayı yeniden açana kadar yeni metin ve dosyalar yalnızca bellekte tutulur, görseller tutulmaz. Kayıtlı geçmişin değişmedi. Yeniden denemek için Pegboard'dan çık, tekrar aç ve Anahtar Zinciri erişimine izin ver.")
        a.runModal()
    }

    // MARK: Çift basış

    func watchCommandKey() {
        updateKeyWatch()
        if !access.trusted, !UserDefaults.standard.bool(forKey: "askedAX") {
            UserDefaults.standard.set(true, forKey: "askedAX")
            show(.welcome)
            Installer.ejectDisks() // Sürükleyerek kurulduysa disk açık kalmıştır.
        }
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.updateKeyWatch() }
    }

    /// Diğer uygulamalardaki tuş olaylarını dinlemek Erişilebilirlik izni ister. İzin yokken, çift basış açıksa
    /// tuşların o anki durumu saniyede 50 kez yoklanır. İzin sonradan verilebilir ya da kaldırılabilir.
    func updateKeyWatch() {
        let trusted = AXIsProcessTrusted()
        if access.trusted != trusted { access.trusted = trusted }
        if trusted, globalMonitor == nil {
            globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] in self?.flagsChanged($0) }
        } else if !trusted, let m = globalMonitor {
            NSEvent.removeMonitor(m)
            globalMonitor = nil
        }
        if trusted || settings.config.doubleTap == nil {
            pollTimer?.invalidate()
            pollTimer = nil
        } else if pollTimer == nil {
            let t = Timer(timeInterval: 0.02, repeats: true) { [weak self] _ in self?.pollFlags() }
            t.tolerance = 0.005
            RunLoop.main.add(t, forMode: .common)
            pollTimer = t
        }
    }

    func pollFlags() {
        let flags = NSEvent.ModifierFlags(rawValue: UInt(CGEventSource.flagsState(.combinedSessionState).rawValue))
            .intersection([.command, .shift, .option, .control])
        guard flags != polledFlags else { return }
        polledFlags = flags
        feed(flags, ProcessInfo.processInfo.systemUptime)
    }

    func flagsChanged(_ e: NSEvent) {
        if globalMonitor != nil { feed(e.modifierFlags, e.timestamp) } // Yoksa yoklama görüyor; iki kez sayılmasın.
    }

    func feed(_ flags: NSEvent.ModifierFlags, _ time: Double) {
        guard settings.recording == nil else { return }
        doubleTap.key = settings.config.doubleTap?.flag
        if doubleTap.feed(flags, time: time, activity: DoubleTap.currentActivity()) { toggle() }
    }

    @objc func showAutoPaste() { panel.orderOut(nil); show(.autoPaste) }

    func show(_ page: Access.Page) {
        access.page = page
        if welcomeWindow == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: WelcomeView(
                access: access, settings: settings,
                onOpen: { [weak self] in self?.welcomeWindow?.close(); self?.showFromMenu() }, onAllow: { [weak self] in self?.requestAccess() },
                onClose: { [weak self] in self?.welcomeWindow?.close() })))
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.level = .floating // Sistem Ayarları açıkken de görünsün.
            w.center()
            welcomeWindow = w
            updateTitles()
        }
        NSApp.activate(ignoringOtherApps: true)
        welcomeWindow?.makeKeyAndOrderFront(nil)
    }

    /// İlk istek Pegboard'u izin listesine ekler ve macOS'un penceresini gösterir; sonrakiler ayar sayfasını açar.
    func requestAccess() {
        if access.asked {
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
            return
        }
        access.asked = true
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    // MARK: Panel

    func makePanel() {
        panel = KeyPanel(contentRect: NSRect(x: 0, y: 0, width: 520, height: 460),
                         styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.delegate = self
        panel.contentView = NSHostingView(rootView: HistoryView(
            store: store, state: state, settings: settings, access: access,
            onAutoPaste: { [weak self] in self?.showAutoPaste() }, onSettings: { [weak self] in self?.showSettings() },
            onPin: { [weak self] in self?.pin($0) }, onDelete: { [weak self] in self?.delete($0) },
            onPick: { [weak self] in self?.pick($0) }))
    }

    @objc func toggle() {
        if panel.isVisible { panel.orderOut(nil); return }
        store.poll()
        target = NSWorkspace.shared.frontmostApplication?.processIdentifier
        state.query = ""
        state.selection = 0
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        if let f = screen?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: f.midX - panel.frame.width / 2, y: f.midY - panel.frame.height / 2 + 60))
        }
        panel.makeKeyAndOrderFront(nil)
        state.opened += 1
    }

    func windowDidResignKey(_ n: Notification) {
        if n.object as? NSWindow === panel { panel.orderOut(nil) } else { settings.cancelRecording() }
    }

    @objc func showSettings() {
        panel.orderOut(nil)
        if settingsWindow == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(settings: settings, access: access, onAutoPaste: { [weak self] in self?.showAutoPaste() })))
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.delegate = self
            w.center()
            settingsWindow = w
            updateTitles()
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    func updateTitles() {
        settingsWindow?.title = L("Pegboard Settings", "Pegboard Ayarları")
        welcomeWindow?.title = L("Welcome to Pegboard", "Pegboard'a Hoş Geldin")
    }

    func handle(_ e: NSEvent) -> Bool {
        // Bileşik karakter yazımı sürerken karışma.
        if let tv = panel.firstResponder as? NSTextView, tv.hasMarkedText() { return false }
        let items = store.search(state.query)
        let current = items.indices.contains(state.selection) ? items[state.selection] : nil
        let pressed = Shortcut(e)
        if pressed == settings.config.pin {
            if let current { pin(current) }
            return true
        }
        if pressed == settings.config.delete {
            if let current { delete(current) }
            return true
        }
        switch e.keyCode {
        case 53: panel.orderOut(nil); return true
        case 125: state.selection = min(state.selection + 1, max(items.count - 1, 0)); return true
        case 126: state.selection = max(state.selection - 1, 0); return true
        case 36, 76: if let current { pick(current) }; return true
        default: break
        }
        guard let ch = e.charactersIgnoringModifiers else { return false }
        if pressed.flags == .command, ch == "," { showSettings(); return true }
        if pressed.flags == settings.config.quick.flag, let n = Int(ch), (1...9).contains(n) {
            if items.indices.contains(n - 1) { pick(items[n - 1]) }
            return true
        }
        return false
    }

    func pin(_ clip: Clip) {
        store.togglePin(clip)
        state.selection = store.search(state.query).firstIndex { $0.id == clip.id } ?? 0
    }

    func delete(_ clip: Clip) {
        let index = store.search(state.query).firstIndex { $0.id == clip.id }
        store.delete(clip)
        // Üstteki bir öğe silinince seçim aynı öğede kalsın.
        if let index, index < state.selection { state.selection -= 1 }
        state.selection = max(0, min(state.selection, store.search(state.query).count - 1))
    }

    /// Sınır küçülünce eski öğeler silinecekse önce sorar.
    func applyLimits(items: Int? = nil, bytes: Int? = nil) -> Bool {
        let extra = store.excess(items: items, bytes: bytes)
        if extra > 0 {
            let a = NSAlert()
            a.messageText = L("Lower the history limit?", "Geçmiş sınırı düşürülsün mü?")
            a.informativeText = L("Older unpinned items will be permanently deleted now (\(extra)).",
                                  "Daha eski, sabitlenmemiş öğeler şimdi kalıcı olarak silinir (\(extra)).")
            a.addButton(withTitle: L("Delete", "Sil"))
            a.addButton(withTitle: L("Cancel", "Vazgeç"))
            guard a.runModal() == .alertFirstButtonReturn else { return false }
        }
        store.setLimits(items: items, bytes: bytes)
        return true
    }

    func pick(_ clip: Clip) {
        panel.orderOut(nil)
        guard store.copy(clip) else { NSSound.beep(); return }
        guard AXIsProcessTrusted() else { return } // İzin yoksa öğe panoda kalır, ⌘V ile yapıştırılır.
        let target = target
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            // Uygulama değiştiyse öğe panoda kalır; kullanıcı istediği yere ⌘V ile yapıştırır.
            guard Keys.canPaste(into: target, frontmost: NSWorkspace.shared.frontmostApplication?.processIdentifier)
            else { NSSound.beep(); return }
            Keys.sendPaste()
        }
    }

    // MARK: Menü

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func add(_ title: String, _ sel: Selector?, on: Bool = false) {
            let i = NSMenuItem(title: title, action: sel, keyEquivalent: "")
            i.target = self
            i.state = on ? .on : .off
            menu.addItem(i)
        }
        let double = settings.config.doubleTap.map { L("double", "çift") + " \($0.symbol)" }
        let hint = double ?? settings.config.hotKey?.label
        add(L("Show History", "Geçmişi Göster") + (hint.map { "  (\($0))" } ?? ""), #selector(showFromMenu))
        add(L("Settings…", "Ayarlar…"), #selector(showSettings))
        menu.addItem(.separator())
        add(L("Pause Recording", "Kaydı Duraklat"), #selector(togglePause), on: store.paused)
        add(L("Open at Login", "Oturum Açılınca Başlat"), #selector(toggleLogin), on: SMAppService.mainApp.status == .enabled)
        if !AXIsProcessTrusted() { add(L("Paste Automatically…", "Otomatik Yapıştır…"), #selector(showAutoPaste)) }
        menu.addItem(.separator())
        add(L("Clear History (keeps pinned)…", "Geçmişi Temizle (sabitlenenler kalır)…"), #selector(clear))
        add(L("Delete All History…", "Tüm Geçmişi Sil…"), #selector(deleteAll))
        add(L("Quit Pegboard", "Pegboard'dan Çık"), #selector(quit))
    }

    @objc func showFromMenu() { DispatchQueue.main.async { if !self.panel.isVisible { self.toggle() } } }
    @objc func togglePause() {
        store.poll()
        store.paused.toggle()
        settings.paused = store.paused
        status.button?.appearsDisabled = store.paused
    }
    @objc func quit() { NSApp.terminate(nil) }

    @objc func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            NSAlert(error: error).runModal()
        }
    }

    @objc func clear() {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = L("Clear history?", "Geçmiş temizlensin mi?")
        a.informativeText = L("All unpinned items will be permanently deleted.", "Sabitlenmemiş tüm öğeler kalıcı olarak silinir.")
        a.addButton(withTitle: L("Clear", "Temizle"))
        a.addButton(withTitle: L("Cancel", "Vazgeç"))
        if a.runModal() == .alertFirstButtonReturn { store.clearUnpinned() }
    }

    @objc func deleteAll() {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = L("Delete all history?", "Tüm geçmiş silinsin mi?")
        a.informativeText = L("All items, including pinned ones, will be permanently deleted.", "Sabitlenenler dahil tüm öğeler kalıcı olarak silinir.")
        a.addButton(withTitle: L("Delete", "Sil"))
        a.addButton(withTitle: L("Cancel", "Vazgeç"))
        if a.runModal() == .alertFirstButtonReturn { store.deleteAll() }
    }

    /// Arama kutusunda ⌘A/⌘C/⌘V çalışsın diye görünmeyen Düzen menüsü.
    func makeEditMenu() {
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        edit.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let holder = NSMenuItem()
        holder.submenu = edit
        let main = NSMenu()
        main.addItem(NSMenuItem())
        main.addItem(holder)
        NSApp.mainMenu = main
    }
}

// AppDelegate geçmişi ve Anahtar Zinciri'ni açar; DMG'deki kopya bunlara dokunmasın.
let delegate: NSApplicationDelegate = Installer.needed() ? InstallDelegate() : AppDelegate()
NSApplication.shared.delegate = delegate
NSApp.setActivationPolicy(.accessory)
NSApp.run()
