#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Generates a crystal-sharp, vector-rendered macOS AppIcon.icns across all Retina resolutions (16px..1024px)
/// with optical size-adaptive stroke & detail scaling so small sizes never turn muddy or blurry.

func srgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> CGColor {
    CGColor(colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!, components: [r, g, b, a])!
}

/// Smooth Apple-style continuous superellipse squircle path inside `rect`.
func squirclePath(in rect: CGRect, radius: CGFloat) -> CGPath {
    let path = CGMutablePath()
    let r = min(radius, min(rect.width, rect.height) * 0.45)
    let k: CGFloat = 0.62 // Superellipse continuous corner feel
    let minX = rect.minX, maxX = rect.maxX, minY = rect.minY, maxY = rect.maxY

    path.move(to: CGPoint(x: minX + r, y: maxY))
    path.addLine(to: CGPoint(x: maxX - r, y: maxY))
    path.addCurve(
        to: CGPoint(x: maxX, y: maxY - r),
        control1: CGPoint(x: maxX - r * (1 - k), y: maxY),
        control2: CGPoint(x: maxX, y: maxY - r * (1 - k))
    )
    path.addLine(to: CGPoint(x: maxX, y: minY + r))
    path.addCurve(
        to: CGPoint(x: maxX - r, y: minY),
        control1: CGPoint(x: maxX, y: minY + r * (1 - k)),
        control2: CGPoint(x: maxX - r * (1 - k), y: minY)
    )
    path.addLine(to: CGPoint(x: minX + r, y: minY))
    path.addCurve(
        to: CGPoint(x: minX, y: minY + r),
        control1: CGPoint(x: minX + r * (1 - k), y: minY),
        control2: CGPoint(x: minX, y: minY + r * (1 - k))
    )
    path.addLine(to: CGPoint(x: minX, y: maxY - r))
    path.addCurve(
        to: CGPoint(x: minX + r, y: maxY),
        control1: CGPoint(x: minX, y: maxY - r * (1 - k)),
        control2: CGPoint(x: minX + r * (1 - k), y: maxY)
    )
    path.closeSubpath()
    return path
}

/// CoreGraphics (bottom-left origin) hardware-fused Notch path hanging from `topY` down to `bottomY`.
func notchHangingPath(
    centerX: CGFloat,
    width: CGFloat,
    topY: CGFloat,
    bottomY: CGFloat,
    topEarR: CGFloat,
    bottomR: CGFloat,
    openTop: Bool
) -> CGPath {
    let p = CGMutablePath()
    let kEar: CGFloat = 0.55228475
    let kCor: CGFloat = 0.58

    let minX = centerX - width * 0.5
    let maxX = centerX + width * 0.5
    let leftWallX = minX + topEarR
    let rightWallX = maxX - topEarR
    let earEndY = topY - topEarR

    if openTop {
        p.move(to: CGPoint(x: leftWallX, y: earEndY))
    } else {
        p.move(to: CGPoint(x: minX, y: topY))
        p.addCurve(
            to: CGPoint(x: leftWallX, y: earEndY),
            control1: CGPoint(x: minX + topEarR * kEar, y: topY),
            control2: CGPoint(x: leftWallX, y: topY - topEarR * (1 - kEar))
        )
    }

    // Left vertical wall
    p.addLine(to: CGPoint(x: leftWallX, y: bottomY + bottomR))

    // Bottom-left continuous corner
    p.addCurve(
        to: CGPoint(x: leftWallX + bottomR, y: bottomY),
        control1: CGPoint(x: leftWallX, y: bottomY + bottomR * (1 - kCor)),
        control2: CGPoint(x: leftWallX + bottomR * (1 - kCor), y: bottomY)
    )

    // Bottom edge
    p.addLine(to: CGPoint(x: rightWallX - bottomR, y: bottomY))

    // Bottom-right continuous corner
    p.addCurve(
        to: CGPoint(x: rightWallX, y: bottomY + bottomR),
        control1: CGPoint(x: rightWallX - bottomR * (1 - kCor), y: bottomY),
        control2: CGPoint(x: rightWallX, y: bottomY + bottomR * (1 - kCor))
    )

    // Right vertical wall
    p.addLine(to: CGPoint(x: rightWallX, y: earEndY))

    if !openTop {
        p.addCurve(
            to: CGPoint(x: maxX, y: topY),
            control1: CGPoint(x: rightWallX, y: topY - topEarR * (1 - kEar)),
            control2: CGPoint(x: maxX - topEarR * kEar, y: topY)
        )
        p.closeSubpath()
    }
    return p
}

func renderIcon(pixelSize: Int) -> CGImage {
    let s = CGFloat(pixelSize)
    let isTiny = pixelSize <= 32
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(
        data: nil,
        width: pixelSize,
        height: pixelSize,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!

    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high

    // Official macOS Sequoia/Tahoe icon optical grid (~9.8% inset; slightly tighter at 16px for legibility)
    let insetRatio: CGFloat = isTiny ? 0.05 : 0.098
    let iconRect = CGRect(
        x: s * insetRatio,
        y: s * insetRatio,
        width: s * (1 - insetRatio * 2),
        height: s * (1 - insetRatio * 2)
    )
    let cornerR = iconRect.width * 0.228
    let tilePath = squirclePath(in: iconRect, radius: cornerR)

    // 1. Subtle macOS icon drop shadow (only on >= 64px so 16/32px stay crisp)
    if !isTiny {
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.018), blur: s * 0.032, color: srgb(0, 0, 0, 0.44))
        ctx.addPath(tilePath)
        ctx.setFillColor(srgb(0.05, 0.07, 0.12, 1.0))
        ctx.fillPath()
        ctx.restoreGState()
    }

    // 2. Clip inside squircle for all interior artwork
    ctx.saveGState()
    ctx.addPath(tilePath)
    ctx.clip()

    // Deep obsidian-sapphire vertical base gradient
    let bgGrad = CGGradient(
        colorsSpace: cs,
        colors: [
            srgb(0.09, 0.14, 0.25, 1.0), // Top luminous midnight blue
            srgb(0.05, 0.08, 0.15, 1.0), // Mid obsidian
            srgb(0.025, 0.035, 0.065, 1.0) // Deep onyx bottom
        ] as CFArray,
        locations: [0.0, 0.52, 1.0]
    )!
    ctx.drawLinearGradient(
        bgGrad,
        start: CGPoint(x: iconRect.midX, y: iconRect.maxY),
        end: CGPoint(x: iconRect.midX, y: iconRect.minY),
        options: []
    )

    // Subtle ambient cyan (left) & indigo (right) glass aura behind the island
    let leftAura = CGGradient(
        colorsSpace: cs,
        colors: [srgb(0.18, 0.76, 1.0, isTiny ? 0.42 : 0.34), srgb(0.18, 0.76, 1.0, 0.0)] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.drawRadialGradient(
        leftAura,
        startCenter: CGPoint(x: iconRect.minX + iconRect.width * 0.24, y: iconRect.minY + iconRect.height * 0.54),
        startRadius: 0,
        endCenter: CGPoint(x: iconRect.minX + iconRect.width * 0.24, y: iconRect.minY + iconRect.height * 0.54),
        endRadius: iconRect.width * 0.56,
        options: []
    )

    let rightAura = CGGradient(
        colorsSpace: cs,
        colors: [srgb(0.56, 0.44, 1.0, isTiny ? 0.40 : 0.32), srgb(0.56, 0.44, 1.0, 0.0)] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.drawRadialGradient(
        rightAura,
        startCenter: CGPoint(x: iconRect.minX + iconRect.width * 0.78, y: iconRect.minY + iconRect.height * 0.50),
        startRadius: 0,
        endCenter: CGPoint(x: iconRect.minX + iconRect.width * 0.78, y: iconRect.minY + iconRect.height * 0.50),
        endRadius: iconRect.width * 0.56,
        options: []
    )

    // 3. Top MacBook display bezel strip so the Notch physically fuses to the top edge
    let bezelH = iconRect.height * (isTiny ? 0.12 : 0.105)
    let bezelBottomY = iconRect.maxY - bezelH
    ctx.setFillColor(srgb(0.015, 0.018, 0.028, 1.0))
    ctx.fill(CGRect(x: iconRect.minX, y: bezelBottomY, width: iconRect.width, height: bezelH + 2))

    // 4. Hero Hanging Dynamic Island / Hardware Notch
    let notchW = iconRect.width * (isTiny ? 0.78 : 0.74)
    let notchH = iconRect.height * (isTiny ? 0.44 : 0.41)
    let notchTopY = bezelBottomY + 0.5
    let notchBottomY = notchTopY - notchH
    let notchTopEarR = iconRect.width * 0.075
    let notchBottomR = iconRect.width * (isTiny ? 0.16 : 0.155)

    let fillNotch = notchHangingPath(
        centerX: iconRect.midX,
        width: notchW,
        topY: notchTopY,
        bottomY: notchBottomY,
        topEarR: notchTopEarR,
        bottomR: notchBottomR,
        openTop: false
    )
    let borderNotch = notchHangingPath(
        centerX: iconRect.midX,
        width: notchW,
        topY: notchTopY,
        bottomY: notchBottomY,
        topEarR: notchTopEarR,
        bottomR: notchBottomR,
        openTop: true
    )

    // Soft colored underglow below the notch
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.025), blur: s * 0.065, color: srgb(0.22, 0.72, 1.0, isTiny ? 0.55 : 0.48))
    ctx.addPath(fillNotch)
    ctx.setFillColor(srgb(0.012, 0.015, 0.024, 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    // Pure pitch-black obsidian island body
    ctx.addPath(fillNotch)
    ctx.setFillColor(srgb(0.012, 0.014, 0.020, 1.0))
    ctx.fillPath()

    // Luminous Cyan -> Ice -> Indigo signature perimeter stroke hugging the notch
    let rimWidth = max(isTiny ? 1.4 : 2.0, iconRect.width * (isTiny ? 0.055 : 0.036))
    ctx.saveGState()
    ctx.addPath(borderNotch)
    ctx.setLineWidth(rimWidth)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.replacePathWithStrokedPath()
    ctx.clip()

    let rimGrad = CGGradient(
        colorsSpace: cs,
        colors: [
            srgb(0.20, 0.82, 1.0, 1.0),
            srgb(0.70, 0.94, 1.0, 1.0),
            srgb(0.58, 0.48, 1.0, 1.0)
        ] as CFArray,
        locations: [0.0, 0.50, 1.0]
    )!
    ctx.drawLinearGradient(
        rimGrad,
        start: CGPoint(x: iconRect.midX - notchW * 0.45, y: notchBottomY),
        end: CGPoint(x: iconRect.midX + notchW * 0.45, y: notchBottomY),
        options: []
    )
    ctx.restoreGState()

    // 5. Crisp geometric 5-bar (3-bar on tiny) luminous waveform inside the Notch
    let barCount = isTiny ? 3 : 5
    let heightFactors: [CGFloat] = isTiny ? [0.46, 0.84, 0.54] : [0.34, 0.66, 0.94, 0.60, 0.36]
    let barMaxH = notchH * (isTiny ? 0.52 : 0.46)
    let barW = iconRect.width * (isTiny ? 0.075 : 0.044)
    let barGap = iconRect.width * (isTiny ? 0.055 : 0.036)
    let totalBarsW = CGFloat(barCount) * barW + CGFloat(barCount - 1) * barGap
    let startX = iconRect.midX - totalBarsW * 0.5
    let centerY = notchBottomY + notchH * 0.48

    for i in 0..<barCount {
        let h = barMaxH * heightFactors[i]
        let x = startX + CGFloat(i) * (barW + barGap)
        let rect = CGRect(x: x, y: centerY - h * 0.5, width: barW, height: h)
        let barPath = CGPath(roundedRect: rect, cornerWidth: barW * 0.5, cornerHeight: barW * 0.5, transform: nil)
        ctx.saveGState()
        ctx.addPath(barPath)
        ctx.clip()
        let t = CGFloat(i) / CGFloat(max(1, barCount - 1))
        let topCol = srgb(0.28 + 0.34 * t, 0.86 - 0.30 * t, 1.0, 1.0)
        let botCol = srgb(0.82, 0.95, 1.0, 0.96)
        let bGrad = CGGradient(colorsSpace: cs, colors: [botCol, topCol] as CFArray, locations: [0.0, 1.0])!
        ctx.drawLinearGradient(bGrad, start: CGPoint(x: rect.midX, y: rect.minY), end: CGPoint(x: rect.midX, y: rect.maxY), options: [])
        ctx.restoreGState()
    }

    // 6. Signature Liquid Flow Ribbon Arc beneath the notch (skipped at 16px for ultra-clean silhouette)
    if pixelSize >= 32 {
        let arcY = iconRect.minY + iconRect.height * 0.24
        let arcSpan = iconRect.width * 0.56
        let arcPath = CGMutablePath()
        arcPath.move(to: CGPoint(x: iconRect.midX - arcSpan * 0.5, y: arcY + iconRect.height * 0.04))
        arcPath.addCurve(
            to: CGPoint(x: iconRect.midX + arcSpan * 0.5, y: arcY + iconRect.height * 0.04),
            control1: CGPoint(x: iconRect.midX - arcSpan * 0.18, y: arcY - iconRect.height * 0.08),
            control2: CGPoint(x: iconRect.midX + arcSpan * 0.18, y: arcY - iconRect.height * 0.08)
        )

        ctx.saveGState()
        ctx.addPath(arcPath)
        ctx.setLineWidth(max(1.5, iconRect.width * (isTiny ? 0.045 : 0.030)))
        ctx.setLineCap(.round)
        ctx.replacePathWithStrokedPath()
        ctx.clip()

        let flowGrad = CGGradient(
            colorsSpace: cs,
            colors: [
                srgb(0.22, 0.78, 1.0, 0.0),
                srgb(0.22, 0.78, 1.0, 0.88),
                srgb(0.72, 0.94, 1.0, 0.95),
                srgb(0.58, 0.48, 1.0, 0.88),
                srgb(0.58, 0.48, 1.0, 0.0)
            ] as CFArray,
            locations: [0.0, 0.20, 0.50, 0.80, 1.0]
        )!
        ctx.drawLinearGradient(
            flowGrad,
            start: CGPoint(x: iconRect.midX - arcSpan * 0.52, y: arcY),
            end: CGPoint(x: iconRect.midX + arcSpan * 0.52, y: arcY),
            options: []
        )
        ctx.restoreGState()
    }

    // 7. Crisp inner glass specular squircle rim
    ctx.saveGState()
    ctx.addPath(tilePath)
    ctx.setLineWidth(max(1.0, s * (isTiny ? 0.032 : 0.008)))
    ctx.setStrokeColor(srgb(1.0, 1.0, 1.0, isTiny ? 0.24 : 0.18))
    ctx.strokePath()
    ctx.restoreGState()

    ctx.restoreGState() // End squircle clip

    return ctx.makeImage()!
}

func savePNG(_ image: CGImage, to url: URL) throws {
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "IconGen", code: 1)
    }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else {
        throw NSError(domain: "IconGen", code: 2)
    }
}

let args = CommandLine.arguments
let outDir = args.count > 1 ? URL(fileURLWithPath: args[1]) : URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let iconsetURL = outDir.appendingPathComponent("AppIcon.iconset")
let fm = FileManager.default
try? fm.removeItem(at: iconsetURL)
try fm.createDirectory(at: iconsetURL, withIntermediateDirectories: true)

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

var rendered: [Int: CGImage] = [:]
for (filename, px) in specs {
    let img = rendered[px] ?? renderIcon(pixelSize: px)
    rendered[px] = img
    try savePNG(img, to: iconsetURL.appendingPathComponent(filename))
}

// Also render a multi-size preview contact sheet (Light + Dark backgrounds, 256, 128, 64, 32, 16) for visual QA
if args.count > 2 {
    let previewURL = URL(fileURLWithPath: args[2])
    let W = 900, H = 440
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(
        data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0,
        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!

    // Top half: Dark mode macOS backdrop; Bottom half: Light mode macOS backdrop
    ctx.setFillColor(srgb(0.11, 0.12, 0.15, 1.0))
    ctx.fill(CGRect(x: 0, y: H / 2, width: W, height: H / 2))
    ctx.setFillColor(srgb(0.93, 0.94, 0.96, 1.0))
    ctx.fill(CGRect(x: 0, y: 0, width: W, height: H / 2))

    let previewSizes: [Int] = [180, 128, 64, 32, 16]
    let sourceSizes: [Int] = [512, 256, 128, 32, 16]
    for row in 0..<2 {
        let cy = CGFloat(row == 0 ? 330 : 110)
        var x: CGFloat = 55
        for idx in 0..<previewSizes.count {
            let drawS = CGFloat(previewSizes[idx])
            let img = rendered[sourceSizes[idx]]!
            ctx.interpolationQuality = drawS <= 32 ? .none : .high
            ctx.draw(img, in: CGRect(x: x, y: cy - drawS * 0.5, width: drawS, height: drawS))
            x += drawS + 46
        }
    }
    try savePNG(ctx.makeImage()!, to: previewURL)
}

print("Generated iconset at \(iconsetURL.path)")
