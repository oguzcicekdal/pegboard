import SwiftUI

final class PanelState: ObservableObject {
    @Published var query = "" { didSet { selection = 0 } }
    @Published var selection = 0
    /// Panel her açıldığında artar; arama kutusuna odaklanmak için.
    @Published var opened = 0
}

struct HistoryView: View {
    @ObservedObject var store: Store
    @ObservedObject var state: PanelState
    @ObservedObject var settings: Settings
    @ObservedObject var access: Access
    var onAutoPaste: () -> Void
    var onSettings: () -> Void
    var onPin: (Clip) -> Void
    var onDelete: (Clip) -> Void
    var onPick: (Clip) -> Void
    @FocusState private var focused: Bool

    var body: some View {
        let items = store.search(state.query)
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField(L("Search history", "Geçmişte ara"), text: $state.query)
                    .textFieldStyle(.plain).font(.title3).focused($focused)
                if store.paused {
                    Label(L("Paused", "Duraklatıldı"), systemImage: "pause.fill").font(.caption).foregroundStyle(.orange)
                }
            }
            .padding(14)
            Divider()
            if items.isEmpty {
                Text(state.query.isEmpty ? L("Nothing copied yet", "Henüz bir şey kopyalanmadı") : L("No results", "Sonuç yok"))
                    .foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(Array(items.enumerated()), id: \.element.id) { i, clip in
                                Row(clip: clip, index: i, selected: i == state.selection,
                                    quick: settings.config.quick.symbol, store: store,
                                    onPin: { onPin(clip) }, onDelete: { onDelete(clip) })
                                    .onTapGesture { onPick(clip) }
                                    .contextMenu {
                                        Button(access.trusted ? L("Paste", "Yapıştır") : L("Copy", "Kopyala")) { onPick(clip) }
                                        Button(clip.pinned ? L("Unpin", "Sabitlemeyi Kaldır") : L("Pin", "Sabitle")) { onPin(clip) }
                                        Divider()
                                        Button(L("Delete", "Sil"), role: .destructive) { onDelete(clip) }
                                    }
                            }
                        }
                        .padding(6)
                    }
                    .onChange(of: state.selection) { i in
                        if items.indices.contains(i) { proxy.scrollTo(items[i].id) }
                    }
                    .onChange(of: state.opened) { _ in
                        if let f = items.first { proxy.scrollTo(f.id, anchor: .top) }
                    }
                }
            }
            Divider()
            HStack(spacing: 14) {
                Text(access.trusted ? L("↩ Paste", "↩ Yapıştır") : L("↩ Copy", "↩ Kopyala")); Text("\(settings.config.quick.symbol)1–9 " + L("Quick pick", "Hızlı seç"))
                Text("\(settings.config.pin.label) " + L("Pin", "Sabitle")); Text("\(settings.config.delete.label) " + L("Delete", "Sil"))
                Spacer()
                if !access.trusted {
                    Button(L("Auto-paste…", "Otomatik yapıştır…"), action: onAutoPaste).buttonStyle(.plain).underline()
                        .help(L("Paste the item you pick without pressing ⌘V", "Seçtiğin öğeyi ⌘V'ye basmadan yapıştır"))
                }
                Text("\(items.count) " + L(items.count == 1 ? "item" : "items", "öğe"))
                Button(action: onSettings) { Image(systemName: "gearshape") }
                    .buttonStyle(.plain).help(L("Settings (⌘,)", "Ayarlar (⌘,)")).accessibilityLabel(L("Settings", "Ayarlar"))
            }
            .font(.caption).foregroundStyle(.secondary).lineLimit(1)
            .padding(.horizontal, 14).padding(.vertical, 8)
        }
        .frame(width: 520, height: 460)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .onAppear { focused = true }
        .onChange(of: state.opened) { _ in focused = true }
    }
}

private struct Row: View {
    let clip: Clip
    let index: Int
    let selected: Bool
    let quick: String
    let store: Store
    let onPin: () -> Void
    let onDelete: () -> Void
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon).frame(width: 18)
                .foregroundStyle(selected ? .white : .secondary)
            VStack(alignment: .leading, spacing: 3) {
                content
                Text([clip.app, clip.date.formatted(.relative(presentation: .named).locale(Language.current.locale))]
                    .compactMap { $0 }.joined(separator: " · "))
                    .font(.caption2).foregroundStyle(selected ? .white.opacity(0.8) : .secondary)
            }
            Spacer(minLength: 4)
            if hovering {
                action(clip.pinned ? "pin.slash" : "pin", clip.pinned ? L("Unpin", "Sabitlemeyi Kaldır") : L("Pin", "Sabitle"), onPin)
                action("trash", L("Delete", "Sil"), onDelete)
            }
            if clip.pinned, !hovering { Image(systemName: "pin.fill").font(.caption).foregroundStyle(selected ? .white : .orange) }
            if index < 9, !hovering {
                Text("\(quick)\(index + 1)").font(.caption.monospaced())
                    .foregroundStyle(selected ? .white.opacity(0.8) : .secondary)
            }
        }
        .foregroundStyle(selected ? .white : .primary)
        .padding(.horizontal, 10).padding(.vertical, 7)
        .background(selected ? Color.accentColor : .clear, in: RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
    }

    private func action(_ icon: String, _ title: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) { Image(systemName: icon).frame(width: 22, height: 22).contentShape(Rectangle()) }
            .buttonStyle(.plain).foregroundStyle(selected ? .white : .secondary)
            .help(title).accessibilityLabel(title)
    }

    @ViewBuilder private var content: some View {
        switch clip.kind {
        case .image:
            if let img = store.thumbnail(clip) {
                Image(nsImage: img).resizable().scaledToFit()
                    .frame(maxWidth: 220, maxHeight: 70, alignment: .leading)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            } else { Text(L("Image", "Görsel")) }
        case .files:
            Text(clip.text.split(separator: "\n").map { ($0 as NSString).lastPathComponent }.joined(separator: ", "))
                .lineLimit(2)
        case .text:
            Text(clip.text.prefix(300).trimmingCharacters(in: .whitespacesAndNewlines)).lineLimit(2)
        }
    }

    private var icon: String {
        switch clip.kind {
        case .image: return "photo"
        case .files: return "doc"
        case .text: return clip.text.hasPrefix("http") ? "link" : "text.alignleft"
        }
    }
}
