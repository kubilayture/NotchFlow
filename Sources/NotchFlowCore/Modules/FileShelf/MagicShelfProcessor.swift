import AppKit
import CoreImage
import Foundation
import Vision

public enum MagicShelfError: Error, LocalizedError, Sendable {
    case unsupportedImage
    case noForegroundSubjectFound
    case exportFailed

    public var errorDescription: String? {
        switch self {
        case .unsupportedImage: return L10n.s("Görsel okunamadı", "Could not read image")
        case .noForegroundSubjectFound: return L10n.s("Ön plan nesnesi bulunamadı", "No foreground subject found")
        case .exportFailed: return L10n.s("Dışa aktarma başarısız", "Export failed")
        }
    }
}

/// 100% on-device Apple Vision + CoreImage processor for Magic Shelf drop actions.
/// Zero network calls, zero API keys, runs locally on Apple Silicon Neural Engine.
public enum MagicShelfProcessor {
    private static let supportedImageExtensions: Set<String> = [
        "png", "jpg", "jpeg", "heic", "heif", "webp", "tiff", "tif", "bmp"
    ]

    public static func isImageFile(_ url: URL) -> Bool {
        supportedImageExtensions.contains(url.pathExtension.lowercased())
    }

    /// Removes the background of an image locally via `VNGenerateForegroundInstanceMaskRequest`
    /// and saves a transparent PNG right beside the original file (`<name>-nobg.png`).
    public static func removeBackground(from sourceURL: URL) async throws -> URL {
        try await Task.detached(priority: .userInitiated) {
            guard let inputCI = CIImage(contentsOf: sourceURL) else {
                throw MagicShelfError.unsupportedImage
            }

            let request = VNGenerateForegroundInstanceMaskRequest()
            let handler = VNImageRequestHandler(ciImage: inputCI, options: [:])
            try handler.perform([request])

            guard let result = request.results?.first else {
                throw MagicShelfError.noForegroundSubjectFound
            }

            let maskedBuffer = try result.generateMaskedImage(
                ofInstances: result.allInstances,
                from: handler,
                croppedToInstancesExtent: false
            )
            let outputCI = CIImage(cvPixelBuffer: maskedBuffer)
            let context = CIContext(options: [.useSoftwareRenderer: false])
            guard let cgImage = context.createCGImage(outputCI, from: outputCI.extent) else {
                throw MagicShelfError.exportFailed
            }

            let rep = NSBitmapImageRep(cgImage: cgImage)
            guard let pngData = rep.representation(using: .png, properties: [:]) else {
                throw MagicShelfError.exportFailed
            }

            let destURL = uniqueOutputURL(near: sourceURL, suffix: "-nobg", ext: "png")
            try pngData.write(to: destURL)
            return destURL
        }.value
    }

    /// Compresses an image to an optimized JPEG (`82%` quality) right beside the original (`<name>-compact.jpg`).
    public static func compressToJPEG(from sourceURL: URL, quality: CGFloat = 0.82) async throws -> URL {
        try await Task.detached(priority: .userInitiated) {
            guard let image = NSImage(contentsOf: sourceURL),
                  let tiff = image.tiffRepresentation,
                  let rep = NSBitmapImageRep(data: tiff),
                  let jpegData = rep.representation(using: .jpeg, properties: [.compressionFactor: quality]) else {
                throw MagicShelfError.exportFailed
            }
            let destURL = uniqueOutputURL(near: sourceURL, suffix: "-compact", ext: "jpg")
            try jpegData.write(to: destURL)
            return destURL
        }.value
    }

    private static func uniqueOutputURL(near source: URL, suffix: String, ext: String) -> URL {
        let dir = source.deletingLastPathComponent()
        let base = source.deletingPathExtension().lastPathComponent
        var candidate = dir.appendingPathComponent("\(base)\(suffix).\(ext)")
        var counter = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = dir.appendingPathComponent("\(base)\(suffix)-\(counter).\(ext)")
            counter += 1
        }
        return candidate
    }
}
