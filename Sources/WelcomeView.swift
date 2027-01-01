import SwiftUI

/// Erişilebilirlik izninin durumu. İzin yalnızca otomatik yapıştırma için gerekir.
final class Access: ObservableObject {
    enum Page { case welcome, autoPaste }
    @Published var trusted = false
    /// macOS'un izin penceresi bir kez gösterildi; sonraki tıklama doğrudan ayar sayfasını açar.
    @Published var asked = false
    @Published var page = Page.welcome
}

/// İlk açılışta kullanımı, istenince otomatik yapıştırma iznini anlatır.
struct WelcomeView: View {
    @ObservedObject var access: Access
    @ObservedObject var settings: Settings
    var onOpen: () -> Void
    var onAllow: () -> Void
    var onClose: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            switch (access.page, access.trusted) {
            case (.welcome, _): welcome
            case (.autoPaste, false): permission
            case (.autoPaste, true): done
            }
            Picker(L("Language", "Dil"), selection: Binding(get: { settings.language }, set: settings.setLanguage)) {
                ForEach(Language.allCases) { Text($0.name).tag($0) }
            }
            .pickerStyle(.segmented).labelsHidden().frame(width: 180)
        }
        .padding(24)
        .frame(width: 380, height: 420)
    }

    @ViewBuilder private var welcome: some View {
        Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 72, height: 72)
        Text(L("Pegboard is ready", "Pegboard hazır")).font(.title2.bold())
        description(L("Everything you copy from now on is kept here.", "Bundan sonra kopyaladıkların burada saklanır."))
        steps([openStep, access.trusted ? L("Pick an item. Pegboard pastes it for you.", "Bir öğe seç. Pegboard senin yerine yapıştırır.")
                                        : L("Pick an item, then paste it with ⌘V.", "Bir öğe seç, sonra ⌘V ile yapıştır.")])
        Spacer(minLength: 0)
        primary(L("Open History", "Geçmişi Aç"), onOpen)
        if !access.trusted {
            secondary(L("Paste automatically (optional)…", "Otomatik yapıştır (isteğe bağlı)…")) { access.page = .autoPaste }
        }
    }

    @ViewBuilder private var permission: some View {
        Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 72, height: 72)
        Text(L("Paste automatically", "Otomatik yapıştırma")).font(.title2.bold())
        description(L("To press ⌘V for you, Pegboard needs the Accessibility permission.",
                      "Senin yerine ⌘V'ye basmak için Pegboard'un Erişilebilirlik iznine ihtiyacı var."))
        steps([L("Click the button below and open System Settings.", "Aşağıdaki düğmeye tıkla ve Sistem Ayarları'nı aç."),
               L("Turn on the switch next to Pegboard.", "Pegboard'un yanındaki anahtarı aç.")])
        Spacer(minLength: 0)
        primary(access.asked ? L("Open System Settings", "Sistem Ayarları'nı Aç") : L("Allow Access…", "İzin Ver…"), onAllow)
        secondary(L("Not now", "Şimdi değil"), onClose)
    }

    @ViewBuilder private var done: some View {
        Image(systemName: "checkmark.circle.fill").font(.system(size: 52)).foregroundStyle(.green).frame(height: 72)
        Text(L("Automatic paste is on", "Otomatik yapıştırma açık")).font(.title2.bold())
        description(L("Pegboard now pastes the item you pick.", "Pegboard artık seçtiğin öğeyi yapıştırır."))
        Spacer(minLength: 0)
        primary(L("Done", "Bitti"), onClose)
    }

    private var openStep: String {
        let double = settings.config.doubleTap?.symbol, key = settings.config.hotKey?.label
        switch (double, key) {
        case let (d?, k?): return L("Press \(d) twice, or \(k), to open your history.", "Geçmişini açmak için \(d) tuşuna iki kez ya da \(k) bas.")
        case let (d?, nil): return L("Press \(d) twice to open your history.", "Geçmişini açmak için \(d) tuşuna iki kez bas.")
        case let (nil, k?): return L("Press \(k) to open your history.", "Geçmişini açmak için \(k) bas.")
        default: return L("Open your history from the menu bar.", "Geçmişini menü çubuğundan aç.")
        }
    }

    private func description(_ s: String) -> some View {
        Text(s).multilineTextAlignment(.center).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }

    private func steps(_ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(lines.enumerated()), id: \.offset) { i, s in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(i + 1)").font(.callout.bold()).foregroundStyle(.secondary)
                    Text(s).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
    }

    private func primary(_ title: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) { Text(title).frame(maxWidth: .infinity) }
            .buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction)
    }

    private func secondary(_ title: String, _ run: @escaping () -> Void) -> some View {
        Button(title, action: run).buttonStyle(.plain).foregroundStyle(.secondary).font(.callout)
    }
}
