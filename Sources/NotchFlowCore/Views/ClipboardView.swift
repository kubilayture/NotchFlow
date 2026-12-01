import AppKit
import SwiftUI

/// Horizontal studio card gallery for Smart Clipboard (RAM):
/// Rich elevated cards for #Hex colors, URLs (1-tap QR), Screenshots (1-tap send to Shelf), and text snippets.
public struct ClipboardView: View {
    public let clipboard: ClipboardController
    public let onSendImageToShelf: ((Data) -> Void)?

    public init(clipboard: ClipboardController, onSendImageToShelf: ((Data) -> Void)? = nil) {
        self.clipboard = clipboard
        self.onSendImageToShelf = onSendImageToShelf
    }

    public var body: some View {
        Group {
            if let qrURL = clipboard.activeQRCodeURL {
                qrPreview(for: qrURL)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else {
                galleryView
                    .transition(.opacity)
            }
        }
        .notchModulePadding()
        .animation(AnimationTokens.tabSwitch, value: clipboard.activeQRCodeURL)
    }

    private var galleryView: some View {
        VStack(alignment: .leading, spacing: NotchTheme.Padding.sectionGap) {
            NotchSectionHeader(
                icon: "doc.on.clipboard.fill",
                accent: NotchTheme.Accent.blue,
                title: L10n.t("Akıllı Pano (RAM)", "Smart Clipboard (RAM)")
            ) {
                if !clipboard.entries.isEmpty {
                    HStack(spacing: 6) {
                        Text("\(clipboard.entries.count)/5")
                            .font(NotchTheme.Typography.micro)
                            .monospacedDigit()
                            .foregroundStyle(NotchTheme.Ink.muted)
                        NotchPillButton(L10n.t("Temizle", "Clear"), tone: .neutral) {
                            withAnimation(AnimationTokens.tabSwitch) {
                                clipboard.clearHistory()
                            }
                        }
                    }
                }
            }

            if clipboard.entries.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "doc.on.clipboard")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(NotchTheme.Ink.secondary)
                    Text(L10n.t("Kopyalanan metin, ekran görüntüsü, #Hex renk veya URL burada görünür", "Copied text, screenshots, #Hex colors, or URLs appear here"))
                        .font(NotchTheme.Typography.caption)
                        .foregroundStyle(NotchTheme.Ink.tertiary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .notchCard(cornerRadius: NotchTheme.Radius.card)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(clipboard.entries) { entry in
                            ClipboardStudioCard(
                                entry: entry,
                                clipboard: clipboard,
                                onSendImageToShelf: onSendImageToShelf
                            )
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func qrPreview(for url: URL) -> some View {
        HStack(spacing: 16) {
            if let img = QRCodeGenerator.generate(for: url.absoluteString, dimension: 100) {
                Image(nsImage: img)
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 100, height: 100)
                    .padding(6)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: NotchTheme.Radius.card, style: .continuous))
                    .shadow(color: Color.black.opacity(0.45), radius: 8, y: 3)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.t("Telefonla Okut", "Scan with Phone"))
                    .font(NotchTheme.Typography.heroTitle)
                    .foregroundStyle(NotchTheme.Ink.primary)
                Text(url.absoluteString)
                    .font(NotchTheme.Typography.caption)
                    .foregroundStyle(NotchTheme.Ink.secondary)
                    .lineLimit(2)

                HStack(spacing: 6) {
                    NotchPillButton(L10n.t("Geri", "Back"), tone: .neutral, compact: false) {
                        clipboard.activeQRCodeURL = nil
                    }
                    NotchPillButton(L10n.t("Aç", "Open"), tone: .solid(NotchTheme.Accent.blue), compact: false) {
                        NSWorkspace.shared.open(url)
                    }
                }
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct ClipboardStudioCard: View {
    let entry: ClipboardEntry
    let clipboard: ClipboardController
    let onSendImageToShelf: ((Data) -> Void)?
    private let hover = HoverTrackingState()

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            switch entry.kind {
            case .hexColor(let hex, let r, let g, let b, let rgb):
                let swatch = Color(red: r, green: g, blue: b)
                HStack(spacing: 7) {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(swatch)
                        .frame(width: 24, height: 24)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .stroke(Color.white.opacity(0.32), lineWidth: 0.6)
                        )
                    VStack(alignment: .leading, spacing: 1) {
                        Text(hex)
                            .font(NotchTheme.Typography.mono)
                            .foregroundStyle(NotchTheme.Ink.primary)
                        Text(rgb)
                            .font(.system(size: 8.5, design: .monospaced))
                            .foregroundStyle(NotchTheme.Ink.tertiary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 2)

                HStack(spacing: 5) {
                    NotchPillButton("RGB", tone: .tinted(swatch)) {
                        clipboard.copyToPasteboard(rgb)
                    }
                    Spacer(minLength: 0)
                    NotchCircleControlButton(systemName: "doc.on.doc", iconSize: 9.5, diameter: 22) {
                        clipboard.copyToPasteboard(hex)
                    }
                }

            case .url(let url):
                HStack(spacing: 5) {
                    Image(systemName: "link")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(NotchTheme.Accent.cyan)
                    Text(url.host ?? "URL")
                        .font(NotchTheme.Typography.cardTitle)
                        .foregroundStyle(NotchTheme.Ink.primary)
                        .lineLimit(1)
                }

                Text(entry.singleLinePreview)
                    .font(NotchTheme.Typography.micro)
                    .foregroundStyle(NotchTheme.Ink.tertiary)
                    .lineLimit(2)

                Spacer(minLength: 0)

                HStack(spacing: 5) {
                    NotchPillButton("QR", systemImage: "qrcode", tone: .solid(NotchTheme.Accent.blue)) {
                        clipboard.activeQRCodeURL = url
                    }
                    Spacer(minLength: 0)
                    NotchCircleControlButton(systemName: "doc.on.doc", iconSize: 9.5, diameter: 22) {
                        clipboard.copyToPasteboard(entry.text)
                    }
                }

            case .image(let pngData, let w, let h):
                HStack(spacing: 7) {
                    if let img = NSImage(data: pngData) {
                        Image(nsImage: img)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 34, height: 30)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .stroke(NotchTheme.Surface.elevatedStroke, lineWidth: 0.5)
                            )
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(L10n.t("Görüntü", "Image"))
                            .font(NotchTheme.Typography.cardTitle)
                            .foregroundStyle(NotchTheme.Ink.primary)
                        Text("\(w)×\(h)")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(NotchTheme.Ink.tertiary)
                    }
                }

                Spacer(minLength: 2)

                HStack(spacing: 5) {
                    if let onSendImageToShelf {
                        NotchPillButton(L10n.t("Rafa", "Shelf"), tone: .solid(NotchTheme.Accent.blue)) {
                            onSendImageToShelf(pngData)
                        }
                    }
                    Spacer(minLength: 0)
                    NotchCircleControlButton(systemName: "doc.on.doc", iconSize: 9.5, diameter: 22) {
                        clipboard.copyImageToPasteboard(pngData)
                    }
                }

            case .text:
                HStack(spacing: 5) {
                    Image(systemName: "text.alignleft")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(NotchTheme.Ink.tertiary)
                    Text(L10n.t("Metin", "Text"))
                        .font(NotchTheme.Typography.micro)
                        .foregroundStyle(NotchTheme.Ink.tertiary)
                }

                Text(entry.singleLinePreview)
                    .font(NotchTheme.Typography.body)
                    .foregroundStyle(NotchTheme.Ink.primary.opacity(0.90))
                    .lineLimit(2)

                Spacer(minLength: 0)

                HStack {
                    Spacer()
                    NotchCircleControlButton(systemName: "doc.on.doc", iconSize: 9.5, diameter: 22) {
                        clipboard.copyToPasteboard(entry.text)
                    }
                }
            }
        }
        .padding(9)
        .frame(width: 146, height: 92, alignment: .topLeading)
        .notchCard(cornerRadius: NotchTheme.Radius.card, isHovered: hover.isHovered)
        .onHover { inside in
            withAnimation(AnimationTokens.hoverMicro) {
                hover.isHovered = inside
            }
        }
    }
}
