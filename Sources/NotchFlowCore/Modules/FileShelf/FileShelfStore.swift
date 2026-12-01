import AppKit
import Foundation
import Observation

public struct ShelfItem: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let url: URL
    public let name: String
    public let sizeDescription: String

    public init(id: UUID = UUID(), url: URL, name: String? = nil, sizeDescription: String? = nil) {
        self.id = id
        self.url = url
        self.name = name ?? url.lastPathComponent
        if let sizeDescription {
            self.sizeDescription = sizeDescription
        } else {
            let values = try? url.resourceValues(forKeys: [.fileSizeKey, .isDirectoryKey])
            if values?.isDirectory == true {
                self.sizeDescription = L10n.s("Klasör", "Folder")
            } else if let bytes = values?.fileSize {
                self.sizeDescription = ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
            } else {
                self.sizeDescription = L10n.s("Dosya", "File")
            }
        }
    }
    public var isImage: Bool {
        MagicShelfProcessor.isImageFile(url)
    }
}

/// Drag-and-drop temporary file staging shelf with one-click AirDrop & on-device Vision Magic Actions.
@MainActor
@Observable
public final class FileShelfStore {
    public private(set) var items: [ShelfItem] = []
    public var isDropTargeted: Bool = false
    public private(set) var processingItemID: UUID?
    public private(set) var lastStatusMessage: String?

    public var onMagicActionFinished: ((String) -> Void)?

    public init() {}

    public func add(urls: [URL]) {
        for url in urls {
            let normalized = url.standardizedFileURL
            if !items.contains(where: { $0.url.standardizedFileURL == normalized }) {
                items.insert(ShelfItem(url: normalized), at: 0)
            }
        }
        // Keep shelf tidy (max 12 staged items)
        if items.count > 12 {
            items = Array(items.prefix(12))
        }
    }

    public func remove(_ item: ShelfItem) {
        items.removeAll { $0.id == item.id }
    }

    public func clearAll() {
        items.removeAll()
    }

    public func shareViaAirDrop(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        if let airDrop = NSSharingService(named: .sendViaAirDrop),
           airDrop.canPerform(withItems: urls) {
            airDrop.perform(withItems: urls)
        } else {
            // Graceful fallback: reveal in Finder if AirDrop unavailable
            NSWorkspace.shared.activateFileViewerSelecting(urls)
        }
    }

    public func revealInFinder(_ item: ShelfItem) {
        NSWorkspace.shared.activateFileViewerSelecting([item.url])
    }

    public func icon(for item: ShelfItem) -> NSImage {
        let img = NSWorkspace.shared.icon(forFile: item.url.path)
        img.size = NSSize(width: 28, height: 28)
        return img
    }

    public func removeBackground(for item: ShelfItem) {
        guard processingItemID == nil, item.isImage else { return }
        processingItemID = item.id
        lastStatusMessage = nil
        Task {
            defer { processingItemID = nil }
            do {
                let outputURL = try await MagicShelfProcessor.removeBackground(from: item.url)
                add(urls: [outputURL])
                let msg = L10n.t("Arka plan silindi: \(outputURL.lastPathComponent)", "Background removed: \(outputURL.lastPathComponent)")
                lastStatusMessage = msg
                onMagicActionFinished?(msg)
            } catch {
                lastStatusMessage = error.localizedDescription
            }
        }
    }

    public func compressImage(for item: ShelfItem) {
        guard processingItemID == nil, item.isImage else { return }
        processingItemID = item.id
        lastStatusMessage = nil
        Task {
            defer { processingItemID = nil }
            do {
                let outputURL = try await MagicShelfProcessor.compressToJPEG(from: item.url)
                add(urls: [outputURL])
                let msg = L10n.t("Sıkıştırıldı: \(outputURL.lastPathComponent)", "Compressed: \(outputURL.lastPathComponent)")
                lastStatusMessage = msg
                onMagicActionFinished?(msg)
            } catch {
                lastStatusMessage = error.localizedDescription
            }
        }
    }
}
