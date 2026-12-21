#!/usr/bin/env swift
// Generates the tvOS app icon and Top Shelf images from Support/VR-logo.png.
// Design: a radial gradient (black in the center to #990000 at the corners)
// under the logo. App icons are layered: gradient = Back, logo = Front.
//
// Run from the repo root:  swift Scripts/make-app-icon.swift

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let logoURL = root.appendingPathComponent("Support/VR-logo.png")
let catalog = root.appendingPathComponent("NDIViewer/Assets.xcassets")
let brand = catalog.appendingPathComponent("App Icon & Top Shelf Image.brandassets")

let red = CGColor(srgbRed: 0x99 / 255.0, green: 0, blue: 0, alpha: 1)
/// Edge color for VRHS Auditorium Monitors's icon, so it's distinguishable from the viewer.
let gray = CGColor(srgbRed: 0x80 / 255.0, green: 0x80 / 255.0, blue: 0x80 / 255.0, alpha: 1)
let black = CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1)
let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!

/// Logo height as a fraction of the image height.
let iconLogoScale = 0.66
let topShelfLogoScale = 0.6

guard let source = CGImageSourceCreateWithURL(logoURL as CFURL, nil),
      let logo = CGImageSourceCreateImageAtIndex(source, 0, nil)
else { fatalError("Couldn't read \(logoURL.path)") }

func makeContext(_ width: Int, _ height: Int) -> CGContext {
    let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.interpolationQuality = .high
    return context
}

func drawGradient(in context: CGContext, _ width: Int, _ height: Int, edge: CGColor = red) {
    let center = CGPoint(x: Double(width) / 2, y: Double(height) / 2)
    let radius = hypot(center.x, center.y) // reach full red at the corners
    let gradient = CGGradient(colorsSpace: colorSpace, colors: [black, edge] as CFArray, locations: [0, 1])!
    context.drawRadialGradient(
        gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius,
        options: [.drawsAfterEndLocation])
}

func drawLogo(in context: CGContext, _ width: Int, _ height: Int, scale: Double) {
    let logoHeight = Double(height) * scale
    let logoWidth = logoHeight * Double(logo.width) / Double(logo.height)
    let rect = CGRect(
        x: (Double(width) - logoWidth) / 2, y: (Double(height) - logoHeight) / 2,
        width: logoWidth, height: logoHeight)
    context.draw(logo, in: rect)
}

func write(_ context: CGContext, to url: URL, opaque: Bool) {
    var image = context.makeImage()!
    if opaque {
        // The Back layer and Top Shelf images must not have an alpha channel.
        let flat = CGContext(
            data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
            space: colorSpace, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        flat.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        image = flat.makeImage()!
    }
    try! FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { fatalError("Couldn't write \(url.path)") }
}

func writeJSON(_ object: Any, to url: URL) {
    try! FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let data = try! JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
    try! data.write(to: url)
}

let info: [String: Any] = ["author": "xcode", "version": 1]

/// A layered app icon: Back (gradient) and Front (logo), at each scale.
func makeIconStack(name: String, width: Int, height: Int, scales: [Int]) {
    let stack = brand.appendingPathComponent("\(name).imagestack")
    writeJSON(["info": info, "layers": [["filename": "Front.imagestacklayer"], ["filename": "Back.imagestacklayer"]]],
              to: stack.appendingPathComponent("Contents.json"))

    for layer in ["Front", "Back"] {
        let layerDir = stack.appendingPathComponent("\(layer).imagestacklayer")
        writeJSON(["info": info], to: layerDir.appendingPathComponent("Contents.json"))
        let imageset = layerDir.appendingPathComponent("Content.imageset")

        var images: [[String: Any]] = []
        for scale in scales {
            let w = width * scale, h = height * scale
            let filename = "\(layer.lowercased())-\(w)x\(h).png"
            let context = makeContext(w, h)
            if layer == "Back" {
                drawGradient(in: context, w, h)
            } else {
                drawLogo(in: context, w, h, scale: iconLogoScale)
            }
            write(context, to: imageset.appendingPathComponent(filename), opaque: layer == "Back")
            images.append(["filename": filename, "idiom": "tv", "scale": "\(scale)x"])
        }
        writeJSON(["images": images, "info": info], to: imageset.appendingPathComponent("Contents.json"))
    }
}

/// A flat Top Shelf image: gradient and logo combined.
func makeTopShelf(name: String, width: Int, height: Int) {
    let imageset = brand.appendingPathComponent("\(name).imageset")
    var images: [[String: Any]] = []
    for scale in [1, 2] {
        let w = width * scale, h = height * scale
        let filename = "topshelf-\(w)x\(h).png"
        let context = makeContext(w, h)
        drawGradient(in: context, w, h)
        drawLogo(in: context, w, h, scale: topShelfLogoScale)
        write(context, to: imageset.appendingPathComponent(filename), opaque: true)
        images.append(["filename": filename, "idiom": "tv", "scale": "\(scale)x"])
    }
    writeJSON(["images": images, "info": info], to: imageset.appendingPathComponent("Contents.json"))
}

try? FileManager.default.removeItem(at: brand)
writeJSON(["info": info], to: catalog.appendingPathComponent("Contents.json"))

makeIconStack(name: "App Icon", width: 400, height: 240, scales: [1, 2])
makeIconStack(name: "App Icon - App Store", width: 1280, height: 768, scales: [1])
makeTopShelf(name: "Top Shelf Image", width: 1920, height: 720)
makeTopShelf(name: "Top Shelf Image Wide", width: 2320, height: 720)

writeJSON([
    "assets": [
        ["filename": "App Icon - App Store.imagestack", "idiom": "tv", "role": "primary-app-icon", "size": "1280x768"],
        ["filename": "App Icon.imagestack", "idiom": "tv", "role": "primary-app-icon", "size": "400x240"],
        ["filename": "Top Shelf Image Wide.imageset", "idiom": "tv", "role": "top-shelf-image-wide", "size": "2320x720"],
        ["filename": "Top Shelf Image.imageset", "idiom": "tv", "role": "top-shelf-image", "size": "1920x720"],
    ],
    "info": info,
], to: brand.appendingPathComponent("Contents.json"))

print("Wrote \(brand.path)")

// MARK: - Mac icons (same design in the standard macOS rounded-square shape):
// red for the viewer, gray for VRHS Auditorium Monitors.

func drawMacIcon(size: Int, edge: CGColor) -> CGContext {
    let context = makeContext(size, size)
    let unit = Double(size) / 1024 // Apple's icon grid is drawn on a 1024-point canvas.
    let tile = CGRect(x: 100 * unit, y: 100 * unit, width: 824 * unit, height: 824 * unit)
    let shape = CGPath(roundedRect: tile, cornerWidth: 185 * unit, cornerHeight: 185 * unit, transform: nil)

    // Soft drop shadow under the tile.
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -10 * unit), blur: 20 * unit,
                      color: CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.35))
    context.addPath(shape)
    context.setFillColor(black)
    context.fillPath()
    context.restoreGState()

    // Gradient tile.
    context.saveGState()
    context.addPath(shape)
    context.clip()
    context.translateBy(x: tile.minX, y: tile.minY)
    drawGradient(in: context, Int(tile.width), Int(tile.height), edge: edge)
    context.restoreGState()

    // Logo, sized to the tile's width.
    let logoWidth = tile.width * 0.78
    let logoHeight = logoWidth * Double(logo.height) / Double(logo.width)
    context.draw(logo, in: CGRect(x: tile.midX - logoWidth / 2, y: tile.midY - logoHeight / 2,
                                  width: logoWidth, height: logoHeight))
    return context
}

for (appFolder, edge) in [("MacViewer", red), ("CameraControl", gray)] {
    let macCatalog = root.appendingPathComponent("\(appFolder)/Assets.xcassets")
    let macIconSet = macCatalog.appendingPathComponent("AppIcon.appiconset")
    try? FileManager.default.removeItem(at: macIconSet)
    writeJSON(["info": info], to: macCatalog.appendingPathComponent("Contents.json"))
    var macImages: [[String: Any]] = []
    for points in [16, 32, 128, 256, 512] {
        for scale in [1, 2] {
            let pixels = points * scale
            let filename = "icon-\(points)@\(scale)x.png"
            write(drawMacIcon(size: pixels, edge: edge), to: macIconSet.appendingPathComponent(filename), opaque: false)
            macImages.append(["filename": filename, "idiom": "mac", "scale": "\(scale)x", "size": "\(points)x\(points)"])
        }
    }
    writeJSON(["images": macImages, "info": info], to: macIconSet.appendingPathComponent("Contents.json"))
    print("Wrote \(macIconSet.path)")
}

// MARK: - iPhone and iPad icon (full square; iOS rounds the corners itself)

let iosCatalog = root.appendingPathComponent("iOSViewer/Assets.xcassets")
let iosIconSet = iosCatalog.appendingPathComponent("AppIcon.appiconset")
try? FileManager.default.removeItem(at: iosIconSet)
writeJSON(["info": info], to: iosCatalog.appendingPathComponent("Contents.json"))

let iosIcon = makeContext(1024, 1024)
drawGradient(in: iosIcon, 1024, 1024)
let iosLogoWidth = 1024 * 0.74
let iosLogoHeight = iosLogoWidth * Double(logo.height) / Double(logo.width)
iosIcon.draw(logo, in: CGRect(x: (1024 - iosLogoWidth) / 2, y: (1024 - iosLogoHeight) / 2,
                              width: iosLogoWidth, height: iosLogoHeight))
write(iosIcon, to: iosIconSet.appendingPathComponent("icon-1024.png"), opaque: true)
writeJSON([
    "images": [["filename": "icon-1024.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"]],
    "info": info,
], to: iosIconSet.appendingPathComponent("Contents.json"))
print("Wrote \(iosIconSet.path)")
