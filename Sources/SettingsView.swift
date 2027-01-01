import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @ObservedObject var settings: Settings
    @ObservedObject var access: Access
    var onAutoPaste: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Form {
                Section {
                    Picker(L("Language", "Dil"), selection: Binding(get: { settings.language }, set: settings.setLanguage)) {
                        ForEach(Language.allCases) { Text($0.name).tag($0) }
                    }
                    Picker(L("Keep in history", "Geçmişte tut"), selection: Binding(get: { settings.limit }, set: settings.setLimit)) {
                        ForEach(Settings.limits, id: \.self) { Text(L("Last \($0) items", "Son \($0) öğe")).tag($0) }
                    }
                    Picker(L("Storage limit", "Disk sınırı"), selection: Binding(get: { settings.sizeMB }, set: settings.setSize)) {
                        ForEach(Settings.sizes, id: \.self) { Text($0 < 1000 ? "\($0) MB" : "\($0 / 1000) GB").tag($0) }
                    }
                }
                Section {
                    LabeledContent(L("Paste automatically", "Otomatik yapıştır")) {
                        if access.trusted { Text(L("On", "Açık")) } else { Button(L("Turn On…", "Aç…"), action: onAutoPaste) }
                    }
                }
                Section(L("Show / hide history", "Geçmişi aç / kapat")) {
                    Picker(L("Double tap", "Çift basış"), selection: Binding(get: { settings.config.doubleTap }, set: settings.setDoubleTap)) {
                        Text(L("Off", "Kapalı")).tag(Mod?.none)
                        ForEach(Mod.allCases) { Text(L("Double", "Çift") + " \($0.symbol)").tag(Mod?.some($0)) }
                    }
                    row(L("Keyboard shortcut", "Klavye kısayolu"), .hotKey)
                }
                Section(L("In the history window", "Geçmiş penceresinde")) {
                    row(L("Pin", "Sabitle"), .pin)
                    row(L("Delete", "Sil"), .delete)
                    Picker(L("Quick pick", "Hızlı seç"), selection: Binding(get: { settings.config.quick }, set: settings.setQuick)) {
                        ForEach([Mod.command, .option, .control]) { Text("\($0.symbol)1–9").tag($0) }
                    }
                }
                Section(L("Don't save copies from", "Şu uygulamalardan kaydetme")) {
                    ForEach(settings.ignoredApps, id: \.self, content: ignoredRow)
                    Button(L("Add App…", "Uygulama Ekle…"), action: addIgnored)
                }
                Section {
                    LabeledContent(L("Version", "Sürüm"),
                                   value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "–")
                    LabeledContent("GitHub") {
                        Link("github.com/oguzcicekdal", destination: URL(string: "https://github.com/oguzcicekdal")!)
                    }
                }
            }
            .formStyle(.grouped)
            HStack {
                Text(settings.message ?? (settings.recording != nil ? L("Press the new shortcut. Esc to cancel.", "Yeni kısayola bas. Vazgeçmek için Esc.") : " "))
                    .font(.callout)
                    .foregroundStyle(settings.message == nil ? Color.secondary : .red)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Button(L("Reset Shortcuts", "Kısayolları Sıfırla")) { settings.reset() }
            }
            .padding(.horizontal, 20).padding(.bottom, 16)
        }
        .frame(width: 440, height: 740)
    }

    private func ignoredRow(_ id: String) -> some View {
        let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
        return HStack {
            if let url { Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable().frame(width: 20, height: 20) }
            Text(url.map { FileManager.default.displayName(atPath: $0.path) } ?? id)
            Spacer()
            Button { settings.setIgnored(id, false) } label: { Image(systemName: "xmark.circle.fill") }
                .buttonStyle(.plain).foregroundStyle(.secondary)
                .help(L("Remove", "Kaldır")).accessibilityLabel(L("Remove", "Kaldır"))
        }
    }

    private func addIgnored() {
        let p = NSOpenPanel()
        p.directoryURL = URL(fileURLWithPath: "/Applications")
        p.allowedContentTypes = [.application]
        p.allowsMultipleSelection = true
        p.prompt = L("Add", "Ekle")
        guard p.runModal() == .OK else { return }
        for id in p.urls.compactMap({ Bundle(url: $0)?.bundleIdentifier }) { settings.setIgnored(id, true) }
    }

    private func row(_ title: String, _ action: Settings.Action) -> some View {
        let active = settings.recording == action
        return LabeledContent(title) {
            HStack(spacing: 6) {
                Button {
                    if active { settings.cancelRecording() } else { settings.beginRecording(action) }
                } label: {
                    Text(active ? L("Press keys…", "Tuşlara bas…") : settings.shortcut(action)?.label ?? L("Set…", "Ata…")).frame(minWidth: 90)
                }
                .tint(active ? .accentColor : nil)
                if action == .hotKey, settings.config.hotKey != nil {
                    Button { settings.clearHotKey() } label: { Image(systemName: "xmark.circle.fill") }
                        .buttonStyle(.plain).foregroundStyle(.secondary)
                        .help(L("Remove shortcut", "Kısayolu kaldır")).accessibilityLabel(L("Remove shortcut", "Kısayolu kaldır"))
                }
            }
        }
    }
}
