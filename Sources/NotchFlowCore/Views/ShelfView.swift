import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Dual-zone studio File Shelf & AirDrop Dock:
/// Left column hosts a 1-tap AirDrop launchpad; right stage holds dropzone or crisp file cards with local Vision BG removal.
public struct ShelfView: View {
    @Bindable public var shelf: FileShelfStore
    private let airDropHover = HoverTrackingState()

    public init(shelf: FileShelfStore) {
        self.shelf = shelf
    }

    public var body: some View {
        HStack(spacing: 12) {
            airDropColumn
            NotchVerticalDivider(height: 98)
            fileStageColumn
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .notchModulePadding()
        .onDrop(of: [.fileURL], isTargeted: $shelf.isDropTargeted) { providers in
            handleDrop(providers: providers)
        }
    }

    private var airDropColumn: some View {
        let hasItems = !shelf.items.isEmpty
        return Button {
            if hasItems {
                shelf.shareViaAirDrop(shelf.items.map(\.url))
            } else {
                NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app/Contents/Applications/AirDrop.app"))
            }
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(NotchTheme.Accent.blue.opacity(hasItems || airDropHover.isHovered ? 0.24 : 0.12))
                        .frame(width: 40, height: 40)
                        .overlay(
                            Circle().stroke(
                                NotchTheme.Accent.blue.opacity(hasItems ? 0.55 : 0.24),
                                lineWidth: NotchTheme.Surface.strokeWidth
                            )
                        )
                    Image(systemName: "airplayaudio")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(hasItems || airDropHover.isHovered ? NotchTheme.Accent.blue : NotchTheme.Ink.secondary)
                        .rotationEffect(.degrees(180))
                }
                .scaleEffect(airDropHover.isHovered ? 1.06 : 1.0)

                VStack(spacing: 2) {
                    Text("AirDrop")
                        .font(NotchTheme.Typography.cardTitle)
                        .foregroundStyle(NotchTheme.Ink.primary)
                        .lineLimit(1)
                    Text(
                        hasItems
                            ? L10n.t("\(shelf.items.count) öğeyi gönder", "Send \(shelf.items.count) items")
                            : L10n.t("Bırak & paylaş", "Drop to share")
                    )
                    .font(NotchTheme.Typography.micro)
                    .foregroundStyle(hasItems ? NotchTheme.Accent.blue : NotchTheme.Ink.tertiary)
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .frame(width: 112)
            .frame(maxHeight: .infinity)
            .notchCard(
                cornerRadius: NotchTheme.Radius.card,
                accent: NotchTheme.Accent.blue,
                isActive: hasItems,
                isHovered: airDropHover.isHovered
            )
            .contentShape(RoundedRectangle(cornerRadius: NotchTheme.Radius.card, style: .continuous))
        }
        .buttonStyle(NotchInteractiveButtonStyle(pressedScale: 0.95))
        .onHover { inside in
            withAnimation(AnimationTokens.hoverMicro) {
                airDropHover.isHovered = inside
            }
        }
        .help(L10n.t("AirDrop ile Paylaş", "Share via AirDrop"))
    }

    @ViewBuilder
    private var fileStageColumn: some View {
        if shelf.items.isEmpty {
            VStack(spacing: 6) {
                Image(systemName: "tray.and.arrow.down.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(shelf.isDropTargeted ? NotchTheme.Accent.blue : NotchTheme.Ink.secondary)
                Text(L10n.t("Dosya veya görsel bırakın", "Drop files or images here"))
                    .font(NotchTheme.Typography.cardTitle)
                    .foregroundStyle(NotchTheme.Ink.primary.opacity(0.92))
                    .lineLimit(1)
                Text(L10n.t("Yerel Vision arka plan silme & hızlı taşıma", "On-device Vision BG removal & quick staging"))
                    .font(NotchTheme.Typography.micro)
                    .foregroundStyle(NotchTheme.Ink.tertiary)
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
                    .minimumScaleFactor(0.88)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: NotchTheme.Radius.card, style: .continuous)
                    .strokeBorder(
                        shelf.isDropTargeted ? NotchTheme.Accent.blue.opacity(0.88) : Color.white.opacity(0.15),
                        style: StrokeStyle(lineWidth: 1.1, dash: [5, 5])
                    )
                    .background(
                        RoundedRectangle(cornerRadius: NotchTheme.Radius.card, style: .continuous)
                            .fill(shelf.isDropTargeted ? NotchTheme.Accent.blue.opacity(0.14) : NotchTheme.Surface.subtleFill)
                    )
            )
        } else {
            VStack(alignment: .leading, spacing: 7) {
                NotchSectionHeader(
                    icon: "tray.full.fill",
                    accent: NotchTheme.Accent.blue,
                    title: L10n.t("\(shelf.items.count) dosya hazır", "\(shelf.items.count) staged")
                ) {
                    NotchPillButton(L10n.t("Temizle", "Clear"), tone: .neutral) {
                        withAnimation(AnimationTokens.tabSwitch) {
                            shelf.clearAll()
                        }
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(shelf.items) { item in
                            ShelfFileCard(item: item, shelf: shelf)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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

private struct ShelfFileCard: View {
    let item: ShelfItem
    let shelf: FileShelfStore
    private let hover = HoverTrackingState()

    var body: some View {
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
                    withAnimation(AnimationTokens.tabSwitch) {
                        shelf.remove(item)
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(hover.isHovered ? NotchTheme.Ink.secondary : NotchTheme.Ink.muted)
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
                                .fill(NotchTheme.Accent.indigo.opacity(0.84))
                                .overlay(
                                    RoundedRectangle(cornerRadius: NotchTheme.Radius.compact, style: .continuous)
                                        .stroke(Color.white.opacity(0.20), lineWidth: NotchTheme.Surface.strokeWidth)
                                )
                        )
                    }
                    .buttonStyle(NotchInteractiveButtonStyle())
                    .help(L10n.t("Apple Vision ile Arka Planı Sil", "Remove Background via Apple Vision"))
                }

                Button {
                    shelf.shareViaAirDrop([item.url])
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 9, weight: .semibold))
                        if !item.isImage {
                            Text("AirDrop")
                                .font(NotchTheme.Typography.micro)
                        }
                    }
                    .foregroundStyle(NotchTheme.Ink.primary)
                    .frame(maxWidth: item.isImage ? 26 : .infinity)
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
        .frame(width: 158)
        .notchCard(cornerRadius: NotchTheme.Radius.card, isHovered: hover.isHovered)
        .onHover { inside in
            withAnimation(AnimationTokens.hoverMicro) {
                hover.isHovered = inside
            }
        }
        .onDrag {
            NSItemProvider(contentsOf: item.url) ?? NSItemProvider()
        }
    }
}
