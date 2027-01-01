import AppKit

/// Uygulama DMG'den açılınca kendini Uygulamalar klasörüne kurar.
enum Installer {
    static let launchArgument = "--installed"

    /// DMG salt okunur bir disktir; macOS'un indirilen uygulamayı geçici olarak açtığı yer (App Translocation) de öyle.
    static func needed(_ app: URL = Bundle.main.bundleURL) -> Bool {
        app.pathExtension == "app" && (try? app.resourceValues(forKeys: [.volumeIsReadOnlyKey]))?.volumeIsReadOnly == true
    }

    /// Önceki kurulumun yeri; yoksa /Applications, oraya yazılamıyorsa ~/Applications.
    static func destination(system: URL = URL(fileURLWithPath: "/Applications"),
                            user: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications")) -> URL {
        let fm = FileManager.default, name = "Pegboard.app"
        let folders = [system, user].filter { fm.isWritableFile(atPath: $0.path) }
        let folder = folders.first { fm.fileExists(atPath: $0.appendingPathComponent(name).path) } ?? folders.first ?? user
        return folder.appendingPathComponent(name)
    }

    /// Önce yanına kopyalar, sonra eskisiyle değiştirir; kopyalama yarıda kalırsa eski sürüm bozulmaz.
    static func install(_ app: URL, to target: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        let temp = try fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: target, create: true)
        defer { try? fm.removeItem(at: temp) }
        let copy = temp.appendingPathComponent(target.lastPathComponent)
        try fm.copyItem(at: app, to: copy)
        // Kullanıcı bu uygulamayı açmayı az önce onayladı; aynı kopya için macOS yeniden sormasın.
        removexattr(copy.path, "com.apple.quarantine", XATTR_NOFOLLOW)
        for case let f as URL in fm.enumerator(at: copy, includingPropertiesForKeys: nil) ?? .init() {
            removexattr(f.path, "com.apple.quarantine", XATTR_NOFOLLOW)
        }
        if fm.fileExists(atPath: target.path) { _ = try fm.replaceItemAt(target, withItemAt: copy) }
        else { try fm.moveItem(at: copy, to: target) }
    }

    /// Kurulumdan sonra açık kalan Pegboard disklerini çıkarır. Diskteki kopyanın kapanmasını bekleyerek birkaç kez dener.
    static func ejectDisks(tries: Int = 5) {
        let fm = FileManager.default
        let disks = (fm.mountedVolumeURLs(includingResourceValuesForKeys: [.volumeIsReadOnlyKey], options: []) ?? []).filter {
            $0.path.hasPrefix("/Volumes/Pegboard") && needed($0.appendingPathComponent("Pegboard.app"))
        }
        for d in disks { try? NSWorkspace.shared.unmountAndEjectDevice(at: d) }
        guard !disks.isEmpty, tries > 1 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { ejectDisks(tries: tries - 1) }
    }
}

final class InstallDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ n: Notification) {
        _ = Settings() // Kayıtlı dili yükler.
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = L("Install Pegboard?", "Pegboard kurulsun mu?")
        a.informativeText = L("Pegboard will be copied to your Applications folder and opened from there.",
                              "Pegboard, Uygulamalar klasörüne kopyalanıp oradan açılacak.")
        a.addButton(withTitle: L("Install", "Kur"))
        a.addButton(withTitle: L("Cancel", "Vazgeç"))
        guard a.runModal() == .alertFirstButtonReturn else { NSApp.terminate(nil); return }
        let target = Installer.destination()
        do {
            quitOthers()
            try Installer.install(Bundle.main.bundleURL, to: target)
        } catch { fail(error); return }
        let c = NSWorkspace.OpenConfiguration()
        c.createsNewApplicationInstance = true
        c.arguments = [Installer.launchArgument]
        NSWorkspace.shared.openApplication(at: target, configuration: c) { _, error in
            DispatchQueue.main.async { if let error { self.fail(error) } else { NSApp.terminate(nil) } }
        }
    }

    /// Çalışan eski sürümü kapatır.
    private func quitOthers() {
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "")
            .filter { $0 != .current }
        others.forEach { $0.terminate() }
        let limit = Date().addingTimeInterval(5)
        while others.contains(where: { !$0.isTerminated }), Date() < limit { RunLoop.main.run(until: Date().addingTimeInterval(0.1)) }
    }

    private func fail(_ error: Error) {
        let a = NSAlert()
        a.messageText = L("Pegboard couldn't be installed", "Pegboard kurulamadı")
        a.informativeText = L("Drag Pegboard to the Applications folder in the disk image window, then open it from there.",
                              "Disk penceresinde Pegboard'u Applications klasörüne sürükle, sonra oradan aç.") + "\n\n" + error.localizedDescription
        a.runModal()
        NSApp.terminate(nil)
    }
}
