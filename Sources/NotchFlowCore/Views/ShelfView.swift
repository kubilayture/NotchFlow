import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Unified Dynamic Island File Staging Shelf with 1-tap AirDrop & local Apple Vision BG removal.
public struct ShelfView: View {
    @Bindable public var shelf: FileShelfStore

    public init(shelf: FileShelfStore) {
        self.shelf = shelf
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: NotchTheme.Padding.sectionGap) {
            if shelf.items.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "tray.and.arrow.down.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(shelf.isDropTargeted ? NotchTheme.Accent.blue : NotchTheme.Ink.secondary)
                    Text(L10n.t("Dosyaları buraya sürükleyip bırakın", "Drag and drop files here"))
                        .font(NotchTheme.Typography.cardTitle)
                        .foregroundStyle(NotchTheme.Ink.primary.opacity(0.92))
                    Text(L10n.t("Geçici raf • tek tıkla AirDrop veya arka plan silme", "Temporary shelf • 1-tap AirDrop or Vision BG removal"))
                        .font(NotchTheme.Typography.caption)
                        .foregroundStyle(NotchTheme.Ink.tertiary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: NotchTheme.Radius.card, style: .continuous)
                        .strokeBorder(
                            shelf.isDropTargeted ? NotchTheme.Accent.blue.opacity(0.88) : Color.white.opacity(0.16),
                            style: StrokeStyle(lineWidth: 1.1, dash: [6, 5])
                        )
                        .background(
                            RoundedRectangle(cornerRadius: NotchTheme.Radius.card, style: .continuous)
                                .fill(shelf.isDropTargeted ? NotchTheme.Accent.blue.opacity(0.14) : NotchTheme.Surface.subtleFill)
                        )
                )
                .padding(.horizontal, NotchTheme.Padding.horizontal)
            } else {
                NotchSectionHeader(
                    icon: "tray.and.arrow.down.fill",
                    accent: NotchTheme.Accent.blue,
                    title: L10n.t("\(shelf.items.count) öğe rafta", "\(shelf.items.count) staged items")
                ) {
                    HStack(spacing: 6) {
                        NotchPillButton("AirDrop", systemImage: "square.and.arrow.up", tone: .solid(NotchTheme.Accent.blue)) {
                            shelf.shareViaAirDrop(shelf.items.map(\.url))
                        }
                        NotchPillButton(L10n.t("Temizle", "Clear"), tone: .neutral) {
                            shelf.clearAll()
                        }
                    }
                }
                .padding(.horizontal, NotchTheme.Padding.horizontal)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: NotchTheme.Padding.itemGap) {
                        ForEach(shelf.items) { item in
                            shelfCard(item)
                        }
                    }
                    .padding(.horizontal, NotchTheme.Padding.horizontal)
                }
                .mask(
                    HStack(spacing: 0) {
                        LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                            .frame(width: 10)
                        Rectangle().fill(.black)
                        LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                            .frame(width: 10)
                    }
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.top, NotchTheme.Padding.top)
        .padding(.bottom, NotchTheme.Padding.bottom)
        .onDrop(of: [.fileURL], isTargeted: $shelf.isDropTargeted) { providers in
            handleDrop(providers: providers)
        }
    }

    private func shelfCard(_ item: ShelfItem) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 7) {
                Image(nsImage: shelf.icon(for: item))
                    .resizable()
                    .frame(width: 26, height: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text(item.name)
                        .font(NotchTheme.Typography.body)
                        .foregroundStyle(NotchTheme.Ink.primary)
                        .lineLimit(1)
                    Text(item.sizeDescription)
                        .font(NotchTheme.Typography.micro)
                        .foregroundStyle(NotchTheme.Ink.tertiary)
                }
                Spacer(minLength: 2)
                Button {
                    shelf.remove(item)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12.5))
                        .foregroundStyle(NotchTheme.Ink.muted)
                        .frame(width: 18, height: 18)
                }
                .buttonStyle(NotchInteractiveButtonStyle())
            }

            HStack(spacing: 5) {
                if item.isImage {
                    Button {
                        shelf.removeBackground(for: item)
                    } label: {
                        HStack(spacing: 3) {
                            if shelf.processingItemID == item.id {
                                ProgressView().controlSize(.mini).tint(.white)
                            } else {
                                Image(systemName: "wand.and.stars")
                                    .font(.system(size: 9, weight: .semibold))
                            }
                            Text(L10n.t("BG Sil", "No BG"))
                                .font(NotchTheme.Typography.micro)
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 23)
                        .background(
                            RoundedRectangle(cornerRadius: NotchTheme.Radius.compact, style: .continuous)
                                .fill(NotchTheme.Accent.indigo.opacity(0.82))
                                .overlay(
                                    RoundedRectangle(cornerRadius: NotchTheme.Radius.compact, style: .continuous)
                                        .stroke(Color.white.opacity(0.20), lineWidth: NotchTheme.Surface.strokeWidth)
                                )
                        )
                    }
                    .buttonStyle(NotchInteractiveButtonStyle())
                    .help(L10n.t("Apple Vision ile Arka Planı Yerel Olarak Sil", "Remove Background Locally via Apple Vision"))
                }

                Button {
                    shelf.shareViaAirDrop([item.url])
                } label: {
                    HStack(spacing: 3.5) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 9, weight: .semibold))
                        if !item.isImage {
                            Text("AirDrop")
                                .font(NotchTheme.Typography.caption)
                        }
                    }
                    .foregroundStyle(NotchTheme.Ink.primary)
                    .frame(maxWidth: item.isImage ? 28 : .infinity)
                    .frame(height: 23)
                    .background(
                        RoundedRectangle(cornerRadius: NotchTheme.Radius.compact, style: .continuous)
                            .fill(NotchTheme.Surface.elevatedFill)
                            .overlay(
                                RoundedRectangle(cornerRadius: NotchTheme.Radius.compact, style: .continuous)
                                    .stroke(NotchTheme.Surface.cardStroke, lineWidth: NotchTheme.Surface.strokeWidth)
                            )
                    )
                }
                .buttonStyle(NotchInteractiveButtonStyle())
                .help(L10n.t("AirDrop ile Paylaş", "Share via AirDrop"))

                Button {
                    shelf.revealInFinder(item)
                } label: {
                    Image(systemName: "folder")
                        .font(.system(size: 10))
                        .foregroundStyle(NotchTheme.Ink.secondary)
                        .frame(width: 26, height: 23)
                        .background(
                            RoundedRectangle(cornerRadius: NotchTheme.Radius.compact, style: .continuous)
                                .fill(NotchTheme.Surface.cardFill)
                                .overlay(
                                    RoundedRectangle(cornerRadius: NotchTheme.Radius.compact, style: .continuous)
                                        .stroke(NotchTheme.Surface.cardStroke, lineWidth: NotchTheme.Surface.strokeWidth)
                                )
                        )
                }
                .buttonStyle(NotchInteractiveButtonStyle())
                .help(L10n.t("Finder'da Göster", "Reveal in Finder"))
            }
        }
        .padding(9)
        .frame(width: 172)
        .notchCard(cornerRadius: NotchTheme.Radius.card)
        .onDrag {
            NSItemProvider(contentsOf: item.url) ?? NSItemProvider()
        }
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        var accepted = false
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                accepted = true
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { data, _ in
                    var resolvedURL: URL?
                    if let rawData = data as? Data {
                        resolvedURL = URL(dataRepresentation: rawData, relativeTo: nil)
                    } else if let url = data as? URL {
                        resolvedURL = url
                    }
                    if let url = resolvedURL {
                        Task { @MainActor in
                            shelf.add(urls: [url])
                        }
                    }
                }
            }
        }
        return accepted
    }
}
