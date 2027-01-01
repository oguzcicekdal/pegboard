import AppKit

/// Seçilen değiştirici tuşa (varsayılan ⌘) art arda iki kez, tek başına basılmasını algılar.
struct DoubleTap {
    static let maxHold = 0.3, maxGap = 0.3
    /// nil: kapalı.
    var key: NSEvent.ModifierFlags? = .command { didSet { if key != oldValue { pressedAt = nil; lastTap = nil } } }
    private var pressedAt: Double?
    private var pressActivity: UInt32 = 0
    private var lastTap: (time: Double, activity: UInt32)?

    /// `activity`: o ana kadarki tuş ve fare basışı sayısı; değiştiyse tuş bir kısayolda kullanılmıştır.
    mutating func feed(_ flags: NSEvent.ModifierFlags, time: Double, activity: UInt32) -> Bool {
        guard let key else { return false }
        let mods = flags.intersection([.command, .shift, .option, .control])
        if mods == key, pressedAt == nil {
            if let t = lastTap, time - t.time > Self.maxGap || t.activity != activity { lastTap = nil }
            pressedAt = time
            pressActivity = activity
            return false
        }
        guard mods.isEmpty, let start = pressedAt, time - start <= Self.maxHold, pressActivity == activity else {
            // Başka bir değiştirici eklendi, uzun basıldı veya kısayol kullanıldı.
            lastTap = nil
            pressedAt = mods.isEmpty ? nil : -.infinity
            return false
        }
        pressedAt = nil
        if lastTap != nil { lastTap = nil; return true }
        lastTap = (time, activity)
        return false
    }

    static func currentActivity() -> UInt32 {
        [CGEventType.keyDown, .leftMouseDown, .rightMouseDown].reduce(0) {
            $0 &+ CGEventSource.counterForEventType(.combinedSessionState, eventType: $1)
        }
    }
}
