import SwiftUI

/// Erişilebilirlik izninin durumu; karşılama penceresi bunu izler.
final class Access: ObservableObject {
    @Published var trusted = false
    /// macOS'un izin penceresi bir kez gösterildi; sonraki tıklama doğrudan ayar sayfasını açar.
    @Published var asked = false
}

/// İlk açılışta Erişilebilirlik iznini anlatır.
struct WelcomeView: View {
    @ObservedObject var access: Access
    @ObservedObject var settings: Settings
    var onAllow: () -> Void
    var onClose: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            if access.trusted {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 52)).foregroundStyle(.green).frame(height: 72)
                Text(L("You're all set", "Her şey hazır")).font(.title2.bold())
                description(openHint)
            } else {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 72, height: 72)
                Text(L("One last step", "Son bir adım kaldı")).font(.title2.bold())
                description(L("To open with a double tap and paste for you, Pegboard needs the Accessibility permission.",
                              "Çift basışla açılmak ve senin yerine yapıştırmak için Pegboard'un Erişilebilirlik iznine ihtiyacı var."))
                VStack(alignment: .leading, spacing: 8) {
                    step(1, L("Click the button below and open System Settings.", "Aşağıdaki düğmeye tıkla ve Sistem Ayarları'nı aç."))
                    step(2, L("Turn on the switch next to Pegboard.", "Pegboard'un yanındaki anahtarı aç."))
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
            }
            Spacer(minLength: 0)
            if access.trusted {
                Button(action: onClose) { Text(L("Done", "Bitti")).frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction)
            } else {
                Button(action: onAllow) {
                    Text(access.asked ? L("Open System Settings", "Sistem Ayarları'nı Aç") : L("Allow Access…", "İzin Ver…")).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction)
                Button(skipTitle, action: onClose).buttonStyle(.plain).foregroundStyle(.secondary).font(.callout)
            }
            Picker(L("Language", "Dil"), selection: Binding(get: { settings.language }, set: settings.setLanguage)) {
                ForEach(Language.allCases) { Text($0.name).tag($0) }
            }
            .pickerStyle(.segmented).labelsHidden().frame(width: 180)
        }
        .padding(24)
        .frame(width: 380, height: 420)
    }

    private var openHint: String {
        if let m = settings.config.doubleTap {
            return L("Press \(m.symbol) twice to open your history. Pegboard is always in the menu bar.",
                     "Geçmişini açmak için \(m.symbol) tuşuna iki kez bas. Pegboard her zaman menü çubuğunda.")
        }
        return L("Pegboard is always in the menu bar.", "Pegboard her zaman menü çubuğunda.")
    }

    private var skipTitle: String {
        guard let key = settings.config.hotKey?.label else { return L("Not now", "Şimdi değil") }
        return L("Not now, I'll use \(key)", "Şimdi değil, \(key) kullanırım")
    }

    private func description(_ s: String) -> some View {
        Text(s).multilineTextAlignment(.center).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }

    private func step(_ n: Int, _ s: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(n)").font(.callout.bold()).foregroundStyle(.secondary)
            Text(s).fixedSize(horizontal: false, vertical: true)
        }
    }
}
