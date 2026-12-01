import AppKit
import CoreImage
import Foundation
import Observation
import SwiftUI

public enum ClipboardContentKind: Equatable, Sendable {
    case hexColor(hex: String, r: Double, g: Double, b: Double, rgbString: String)
    case url(URL)
    case image(pngData: Data, width: Int, height: Int)
    case text
}

public struct ClipboardEntry: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let text: String
    public let kind: ClipboardContentKind
    public let capturedAt: Date

    public init(id: UUID = UUID(), text: String, kind: ClipboardContentKind? = nil, capturedAt: Date = .now) {
        self.id = id
        self.text = text
        self.kind = kind ?? ClipboardAnalyzer.classify(text)
        self.capturedAt = capturedAt
    }

    public var singleLinePreview: String {
        text.replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// Pure, unit-testable smart clipboard classifier for Hex Colors and URLs.
public enum ClipboardAnalyzer {
    public static func classify(_ raw: String) -> ClipboardContentKind {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let hexResult = parseHexColor(trimmed) {
            return hexResult
        }
        if let url = parseWebURL(trimmed) {
            return .url(url)
        }
        return .text
    }

    public static func parseHexColor(_ input: String) -> ClipboardContentKind? {
        guard input.hasPrefix("#") else { return nil }
        let hexBody = String(input.dropFirst())
        let normalized: String
        switch hexBody.count {
        case 3:
            normalized = hexBody.map { "\($0)\($0)" }.joined()
        case 6:
            normalized = hexBody
        case 8:
            normalized = String(hexBody.prefix(6))
        default:
            return nil
        }

        guard normalized.allSatisfy({ $0.isHexDigit }),
              let value = UInt32(normalized, radix: 16) else {
            return nil
        }

        let rInt = Int((value >> 16) & 0xFF)
        let gInt = Int((value >> 8) & 0xFF)
        let bInt = Int(value & 0xFF)
        let rgb = "rgb(\(rInt), \(gInt), \(bInt))"
        return .hexColor(
            hex: "#\(normalized.uppercased())",
            r: Double(rInt) / 255.0,
            g: Double(gInt) / 255.0,
            b: Double(bInt) / 255.0,
            rgbString: rgb
        )
    }

    public static func parseWebURL(_ input: String) -> URL? {
        guard !input.contains(" "), !input.contains("\n"),
              let url = URL(string: input),
              let scheme = url.scheme?.lowercased(),
              (scheme == "http" || scheme == "https"),
              let host = url.host,
              host.contains(".") else {
            return nil
        }
        return url
    }
}

/// Generates crisp, scannable QR code images completely on-device via CoreImage.
public enum QRCodeGenerator {
    public static func generate(for string: String, dimension: CGFloat = 128) -> NSImage? {
        guard let data = string.data(using: .utf8),
              let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")

        guard let output = filter.outputImage, output.extent.width > 0 else { return nil }
        let scale = dimension / output.extent.width
        let scaled = output.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let context = CIContext(options: [.useSoftwareRenderer: false])
        guard let cg = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return NSImage(cgImage: cg, size: NSSize(width: dimension, height: dimension))
    }
}

/// Privacy-first, zero-polling Smart Clipboard controller:
/// Reads NSPasteboard ONLY when the notch expands (0.0% idle CPU) and keeps history strictly in RAM (max 5 items).
@MainActor
@Observable
public final class ClipboardController: NotchModule {
    public let moduleID = "clipboard"
    public private(set) var isRunning = false
    public private(set) var entries: [ClipboardEntry] = []
    public var activeQRCodeURL: URL?

    private var lastChangeCount: Int = -1
    private var isPreviewMode = false

    public init() {}

    public func start() {
        isRunning = true
        syncFromPasteboard()
    }

    public func stop() {
        isRunning = false
        activeQRCodeURL = nil
    }

    public func onNotchExpanded() {
        guard isRunning, !isPreviewMode else { return }
        syncFromPasteboard()
    }

    public func syncFromPasteboard() {
        let pb = NSPasteboard.general
        guard pb.changeCount != lastChangeCount else { return }
        lastChangeCount = pb.changeCount

        // Check for pasted images / screenshots first (PNG or TIFF)
        if let pngData = pb.data(forType: .png), !pngData.isEmpty,
           let img = NSImage(data: pngData) {
            let (w, h) = pixelDimensions(of: img)
            pushImage(pngData: pngData, width: w, height: h, syncChangeCount: false)
            return
        }
        if let tiffData = pb.data(forType: .tiff), !tiffData.isEmpty,
           let rep = NSBitmapImageRep(data: tiffData),
           let pngData = rep.representation(using: .png, properties: [:]) {
            pushImage(pngData: pngData, width: rep.pixelsWide, height: rep.pixelsHigh, syncChangeCount: false)
            return
        }

        guard let text = pb.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else { return }

        push(text: text)
    }

    public func push(text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        entries.removeAll { $0.text == trimmed }
        entries.insert(ClipboardEntry(text: trimmed), at: 0)
        if entries.count > 5 {
            entries = Array(entries.prefix(5))
        }
    }

    public func pushImage(pngData: Data, width: Int, height: Int, syncChangeCount: Bool = true) {
        guard !pngData.isEmpty else { return }
        if syncChangeCount {
            lastChangeCount = NSPasteboard.general.changeCount
        }
        entries.removeAll { entry in
            if case .image(let existing, _, _) = entry.kind {
                return existing.count == pngData.count && existing.prefix(64) == pngData.prefix(64)
            }
            return false
        }
        let entry = ClipboardEntry(
            text: L10n.t("Ekran Görüntüsü (\(width)×\(height))", "Screenshot (\(width)×\(height))"),
            kind: .image(pngData: pngData, width: width, height: height)
        )
        entries.insert(entry, at: 0)
        if entries.count > 5 {
            entries = Array(entries.prefix(5))
        }
    }

    public func copyToPasteboard(_ text: String) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(text, forType: .string)
        lastChangeCount = pb.changeCount
    }

    public func copyImageToPasteboard(_ pngData: Data) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setData(pngData, forType: .png)
        if let img = NSImage(data: pngData), let tiff = img.tiffRepresentation {
            pb.setData(tiff, forType: .tiff)
        }
        lastChangeCount = pb.changeCount
    }

    private func pixelDimensions(of image: NSImage) -> (Int, Int) {
        if let rep = image.representations.first, rep.pixelsWide > 0, rep.pixelsHigh > 0 {
            return (rep.pixelsWide, rep.pixelsHigh)
        }
        return (Int(image.size.width.rounded()), Int(image.size.height.rounded()))
    }

    public func clearHistory() {
        entries.removeAll()
        activeQRCodeURL = nil
    }

    public func injectPreviewEntries(_ items: [String]) {
        isPreviewMode = true
        entries = items.prefix(5).map { ClipboardEntry(text: $0) }
    }
}
