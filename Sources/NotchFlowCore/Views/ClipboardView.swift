import AppKit
import SwiftUI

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
            } else {
                listView
            }
        }
        .notchModulePadding()
    }

    private var listView: some View {
        VStack(alignment: .leading, spacing: NotchTheme.Padding.sectionGap) {
            NotchSectionHeader(
                icon: "doc.on.clipboard.fill",
                accent: NotchTheme.Accent.blue,
                title: L10n.t("Akıllı Pano (RAM)", "Smart Clipboard (RAM)")
            ) {
                if !clipboard.entries.isEmpty {
                    NotchPillButton(L10n.t("Temizle", "Clear"), tone: .neutral) {
                        clipboard.clearHistory()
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
            } else {
                VStack(spacing: 5) {
                    ForEach(clipboard.entries.prefix(3)) { entry in
                        entryRow(entry)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func entryRow(_ entry: ClipboardEntry) -> some View {
        HStack(spacing: 8) {
            switch entry.kind {
            case .hexColor(let hex, let r, let g, let b, let rgb):
                Circle()
                    .fill(Color(red: r, green: g, blue: b))
                    .frame(width: 16, height: 16)
                    .overlay(Circle().stroke(Color.white.opacity(0.45), lineWidth: 0.7))

                Text(hex)
                    .font(NotchTheme.Typography.mono)
                    .foregroundStyle(NotchTheme.Ink.primary)
                Text(rgb)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(NotchTheme.Ink.tertiary)
                    .lineLimit(1)

                Spacer()

                NotchPillButton("RGB", tone: .neutral) {
                    clipboard.copyToPasteboard(rgb)
                }

            case .url(let url):
                Image(systemName: "link")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(NotchTheme.Accent.cyan)
                    .frame(width: 16)

                Text(url.host ?? entry.singleLinePreview)
                    .font(NotchTheme.Typography.body)
                    .foregroundStyle(NotchTheme.Ink.primary.opacity(0.92))
                    .lineLimit(1)

                Spacer()

                NotchPillButton("QR", systemImage: "qrcode", tone: .solid(NotchTheme.Accent.blue)) {
                    clipboard.activeQRCodeURL = url
                }

                copyIconButton {
                    clipboard.copyToPasteboard(entry.text)
                }

            case .image(let pngData, let w, let h):
                if let img = NSImage(data: pngData) {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 24, height: 22)
                        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .stroke(NotchTheme.Surface.elevatedStroke, lineWidth: NotchTheme.Surface.strokeWidth)
                        )
                } else {
                    Image(systemName: "photo")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(NotchTheme.Accent.blue)
                        .frame(width: 24)
                }

                VStack(alignment: .leading, spacing: 0.5) {
                    Text(L10n.t("Ekran Görüntüsü", "Screenshot"))
                        .font(NotchTheme.Typography.body)
                        .foregroundStyle(NotchTheme.Ink.primary.opacity(0.92))
                        .lineLimit(1)
                    Text("\(w)×\(h) PNG")
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(NotchTheme.Ink.tertiary)
                }

                Spacer()

                if let onSendImageToShelf {
                    NotchPillButton(L10n.t("Rafa", "Shelf"), tone: .solid(NotchTheme.Accent.blue)) {
                        onSendImageToShelf(pngData)
                    }
                }

                copyIconButton {
                    clipboard.copyImageToPasteboard(pngData)
                }

            case .text:
                Image(systemName: "text.alignleft")
                    .font(.system(size: 10.5))
                    .foregroundStyle(NotchTheme.Ink.tertiary)
                    .frame(width: 16)

                Text(entry.singleLinePreview)
                    .font(NotchTheme.Typography.body)
                    .foregroundStyle(NotchTheme.Ink.primary.opacity(0.88))
                    .lineLimit(1)

                Spacer()

                copyIconButton {
                    clipboard.copyToPasteboard(entry.text)
                }
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 32)
        .notchCard(cornerRadius: NotchTheme.Radius.row)
    }

    private func copyIconButton(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: "doc.on.doc")
                .font(.system(size: 10))
                .foregroundStyle(NotchTheme.Ink.secondary)
                .frame(width: 22, height: 22)
                .background(
                    Circle()
                        .fill(NotchTheme.Surface.elevatedFill)
                        .overlay(Circle().stroke(NotchTheme.Surface.cardStroke, lineWidth: NotchTheme.Surface.strokeWidth))
                )
        }
        .buttonStyle(NotchInteractiveButtonStyle())
        .help(L10n.t("Panoya Kopyala", "Copy to Clipboard"))
    }

    private func qrPreview(for url: URL) -> some View {
        HStack(spacing: 16) {
            if let img = QRCodeGenerator.generate(for: url.absoluteString, dimension: 104) {
                Image(nsImage: img)
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 104, height: 104)
                    .padding(6)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: NotchTheme.Radius.card, style: .continuous))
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
