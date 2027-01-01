import AppKit

/// Tek başına seçilebilen değiştirici tuş (çift basış ve hızlı seçim için).
enum Mod: String, Codable, CaseIterable, Identifiable {
    case command, option, control, shift
    var id: String { rawValue }
    var flag: NSEvent.ModifierFlags {
        switch self {
        case .command: return .command
        case .option: return .option
        case .control: return .control
        case .shift: return .shift
        }
    }
    var symbol: String {
        switch self {
        case .command: return "⌘"
        case .option: return "⌥"
        case .control: return "⌃"
        case .shift: return "⇧"
        }
    }
}

struct Shortcut: Codable, Equatable {
    static let relevant: NSEvent.ModifierFlags = [.command, .option, .control, .shift]
    let keyCode: UInt16
    private let mods: UInt

    init(_ keyCode: UInt16, _ flags: NSEvent.ModifierFlags) {
        self.keyCode = keyCode
        mods = flags.intersection(Self.relevant).rawValue
    }

    init(_ e: NSEvent) { self.init(e.keyCode, e.modifierFlags) }

    var flags: NSEvent.ModifierFlags { .init(rawValue: mods) }

    /// Apple'ın sırasıyla: ⌃⌥⇧⌘ ve tuş.
    var label: String {
        [Mod.control, .option, .shift, .command].filter { flags.contains($0.flag) }.map(\.symbol).joined()
            + Keys.label(keyCode)
    }
}

/// Düzenlenebilir kısayollar. Her değişiklik hemen uygulanır ve kaydedilir.
final class Settings: ObservableObject {
    enum Action: CaseIterable { case hotKey, pin, delete }

    struct Config: Codable, Equatable {
        var doubleTap: Mod? = .command
        var hotKey: Shortcut? = Shortcut(Keys.code(for: "v") ?? 9, [.control, .command])
        var pin = Shortcut(Keys.code(for: "p") ?? 35, .command)
        var delete = Shortcut(51, .command)
        var quick = Mod.command
    }

    @Published private(set) var config: Config
    @Published private(set) var language: Language
    static let limits = [30, 50, 100, 300, 500, 1000]
    @Published private(set) var limit: Int
    /// Sabitlenmemiş öğelerin toplam boyut sınırı, MB.
    static let sizes = [100, 250, 500, 1000, 2000, 5000]
    @Published private(set) var sizeMB: Int
    /// Kopyalananları kaydedilmeyen uygulamaların kimlikleri.
    @Published private(set) var ignoredApps: [String]
    @Published private(set) var message: String?
    /// Şu an yeni tuşu beklenen kısayol.
    @Published private(set) var recording: Action?

    /// Genel kısayolu sisteme kaydeder (nil: kaldırır); başka uygulamadaysa false döner.
    var applyHotKey: (Shortcut?) -> Bool = { _ in true }
    var onLanguageChange: () -> Void = {}
    var onIgnoredAppsChange: () -> Void = {}
    /// Yeni geçmiş sınırını uygular; kullanıcı vazgeçerse false döner.
    var applyLimit: (Int) -> Bool = { _ in true }
    var applySize: (Int) -> Bool = { _ in true }
    /// Kaydı duraklatma; uygulama yeniden açılınca da sürer.
    var paused: Bool {
        get { defaults.bool(forKey: "paused") }
        set { defaults.set(newValue, forKey: "paused") }
    }
    private let defaults: UserDefaults
    private static let key = "shortcuts"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        language = defaults.string(forKey: "language").flatMap(Language.init) ?? .en
        let saved = defaults.integer(forKey: "historyLimit")
        ignoredApps = defaults.stringArray(forKey: "ignoredApps") ?? []
        limit = Self.limits.contains(saved) ? saved : 300
        let size = defaults.integer(forKey: "historySizeMB")
        sizeMB = Self.sizes.contains(size) ? size : 500
        config = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Config.self, from: $0) } ?? Config()
        Language.current = language
    }

    func start() { registerHotKey() }

    func shortcut(_ a: Action) -> Shortcut? {
        switch a {
        case .hotKey: return config.hotKey
        case .pin: return config.pin
        case .delete: return config.delete
        }
    }

    // MARK: Kısayol kaydetme

    func beginRecording(_ a: Action) {
        message = nil
        recording = a
        _ = applyHotKey(nil) // Mevcut genel kısayol da yeniden yakalanabilsin.
    }

    func cancelRecording() {
        guard recording != nil else { return }
        recording = nil
        registerHotKey()
    }

    /// Kayıt sırasında basılan tuş. Geçersizse nedenini gösterir ve beklemeyi sürdürür.
    func record(_ s: Shortcut) {
        guard let a = recording else { return }
        if s.keyCode == 53, s.flags.isEmpty { cancelRecording(); return }
        if let p = problem(s, for: a) { message = p; return }
        if a == .hotKey, !applyHotKey(s) {
            message = L("\(s.label) is used by another app.", "\(s.label) başka bir uygulama tarafından kullanılıyor.")
            return
        }
        recording = nil
        message = nil
        switch a {
        case .hotKey: config.hotKey = s
        case .pin: config.pin = s
        case .delete: config.delete = s
        }
        save()
        if a != .hotKey { registerHotKey() }
    }

    func problem(_ s: Shortcut, for a: Action) -> String? {
        if s.flags.subtracting(.shift).isEmpty { return L("Choose a shortcut that includes ⌘, ⌥ or ⌃.", "⌘, ⌥ veya ⌃ içeren bir kısayol seç.") }
        let ch = Keys.character(s.keyCode, command: true)
        if s.flags == .command, ["a", "c", "v", "x", "z", "q", "w", ","].contains(ch) {
            return L("\(s.label) is a standard Mac shortcut and can't be used.", "\(s.label) standart bir Mac kısayolu, seçilemez.")
        }
        if Action.allCases.contains(where: { $0 != a && shortcut($0) == s }) { return L("\(s.label) is already in use.", "\(s.label) zaten kullanılıyor.") }
        if Self.isQuick(s, config.quick) { return L("\(s.label) is used for quick pick.", "\(s.label) hızlı seçimde kullanılıyor.") }
        return nil
    }

    private static func isQuick(_ s: Shortcut, _ m: Mod) -> Bool {
        s.flags == m.flag && (1...9).contains(Int(Keys.character(s.keyCode, command: false)) ?? 0)
    }

    // MARK: Diğer ayarlar

    func setIgnored(_ id: String, _ on: Bool) {
        ignoredApps.removeAll { $0 == id }
        if on { ignoredApps.append(id) }
        defaults.set(ignoredApps, forKey: "ignoredApps")
        onIgnoredAppsChange()
    }

    func setLimit(_ n: Int) {
        guard n != limit else { return }
        guard applyLimit(n) else { objectWillChange.send(); return } // Seçici eski değere dönsün.
        limit = n
        defaults.set(n, forKey: "historyLimit")
    }

    func setSize(_ mb: Int) {
        guard mb != sizeMB else { return }
        guard applySize(mb) else { objectWillChange.send(); return }
        sizeMB = mb
        defaults.set(mb, forKey: "historySizeMB")
    }

    /// Boyut hiç seçilmediyse eldeki geçmişi silmeyecek bir sınırla başlar (eski sürümde sınır yoktu).
    func fitSize(to bytes: Int) {
        guard defaults.object(forKey: "historySizeMB") == nil, bytes > sizeMB * 1_000_000 else { return }
        sizeMB = Self.sizes.first { $0 * 1_000_000 >= bytes } ?? Self.sizes.last!
        defaults.set(sizeMB, forKey: "historySizeMB")
    }

    func setLanguage(_ l: Language) {
        Language.current = l
        language = l
        message = nil
        defaults.set(l.rawValue, forKey: "language")
        onLanguageChange()
    }

    func setDoubleTap(_ m: Mod?) { config.doubleTap = m; message = nil; save() }

    func setQuick(_ m: Mod) {
        if let s = Action.allCases.compactMap(shortcut).first(where: { Self.isQuick($0, m) }) {
            message = L("\(s.label) is used for another action.", "\(s.label) başka bir işlemde kullanılıyor.")
            return
        }
        config.quick = m
        message = nil
        save()
    }

    func clearHotKey() {
        cancelRecording()
        config.hotKey = nil
        message = nil
        save()
        registerHotKey()
    }

    func reset() {
        recording = nil
        config = Config()
        message = nil
        save()
        registerHotKey()
    }

    private func registerHotKey() {
        if !applyHotKey(config.hotKey), let s = config.hotKey {
            message = L("\(s.label) is used by another app.", "\(s.label) başka bir uygulama tarafından kullanılıyor.")
        }
    }

    private func save() {
        if let d = try? JSONEncoder().encode(config) { defaults.set(d, forKey: Self.key) }
    }
}
