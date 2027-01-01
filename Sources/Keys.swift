import AppKit
import Carbon.HIToolbox

enum Keys {
    /// Tuşun etkin klavye düzeninde ürettiği karakter; yoksa boş.
    /// `command`: bazı düzenler ⌘ basılıyken QWERTY'ye döner.
    static func character(_ code: UInt16, command: Bool) -> String {
        guard let src = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let ptr = TISGetInputSourceProperty(src, kTISPropertyUnicodeKeyLayoutData) else { return "" }
        let data = Unmanaged<CFData>.fromOpaque(ptr).takeUnretainedValue() as Data
        return data.withUnsafeBytes { raw -> String in
            guard let layout = raw.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return "" }
            var dead: UInt32 = 0, len = 0
            var chars = [UniChar](repeating: 0, count: 4)
            let mods = command ? UInt32(cmdKey >> 8) & 0xFF : 0
            let st = UCKeyTranslate(layout, code, UInt16(kUCKeyActionDown), mods, UInt32(LMGetKbdType()),
                                    OptionBits(kUCKeyTranslateNoDeadKeysMask), &dead, 4, &len, &chars)
            return st == noErr ? String(utf16CodeUnits: chars, count: len) : ""
        }
    }

    /// Harfin etkin klavye düzenindeki tuş kodu (Türkçe F gibi düzenlerde farklıdır).
    static func code(for letter: String) -> UInt16? {
        (UInt16(0)..<128).first { character($0, command: true) == letter }
    }

    private static let names: [Int: String] = [
        kVK_Return: "↩", kVK_ANSI_KeypadEnter: "⌤", kVK_Tab: "⇥", kVK_Delete: "⌫",
        kVK_ForwardDelete: "⌦", kVK_Escape: "⎋", kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑",
        kVK_DownArrow: "↓", kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7",
        kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12", kVK_F13: "F13",
        kVK_F14: "F14", kVK_F15: "F15", kVK_F16: "F16", kVK_F17: "F17", kVK_F18: "F18", kVK_F19: "F19",
        kVK_F20: "F20",
    ]

    static func label(_ code: UInt16) -> String {
        if let n = names[Int(code)] { return n }
        if Int(code) == kVK_Space { return L("Space", "Boşluk") }
        let c = character(code, command: false)
        if c.isEmpty { return L("Key", "Tuş") + " \(code)" }
        // İngilizcede ı da I olur; i ile karışmasın diye olduğu gibi kalır.
        return Language.current == .en && c == "ı" ? c : c.uppercased(with: Language.current.locale)
    }

    /// ⌘V yalnızca geçmiş açıldığında önde olan uygulamaya gider; arada başka uygulama öne geçtiyse gönderilmez.
    static func canPaste(into target: pid_t?, frontmost: pid_t?) -> Bool { target != nil && target == frontmost }

    static func sendPaste() {
        let src = CGEventSource(stateID: .combinedSessionState)
        let v = code(for: "v") ?? UInt16(kVK_ANSI_V)
        for down in [true, false] {
            let e = CGEvent(keyboardEventSource: src, virtualKey: v, keyDown: down)
            e?.flags = .maskCommand
            e?.post(tap: .cghidEventTap)
        }
    }

    private static var action: (() -> Void)?
    private static var ref: EventHotKeyRef?

    static func onHotKey(_ handler: @escaping () -> Void) {
        action = handler
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in Keys.action?(); return noErr }, 1, &spec, nil, nil)
    }

    /// Genel kısayolu değiştirir; nil kaldırır. Kısayol başka uygulamadaysa false döner.
    static func setHotKey(_ s: Shortcut?) -> Bool {
        if let ref { UnregisterEventHotKey(ref) }
        ref = nil
        guard let s else { return true }
        var mods = 0
        if s.flags.contains(.command) { mods |= cmdKey }
        if s.flags.contains(.option) { mods |= optionKey }
        if s.flags.contains(.control) { mods |= controlKey }
        if s.flags.contains(.shift) { mods |= shiftKey }
        let id = EventHotKeyID(signature: OSType(0x50454742), id: 1)
        return RegisterEventHotKey(UInt32(s.keyCode), UInt32(mods), id, GetApplicationEventTarget(), 0, &ref) == noErr
    }
}
