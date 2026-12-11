// Renders every launcher icon from the masters in assets/icon/. Run on macOS, from the repo root:
//   swift tool/build_icons.swift
// The masters are drawn past their 1024 px frame on purpose: Android's adaptive icons need that bleed.
import AppKit

let androidRes = "android/app/src/main/res"
let iosCatalog = "ios/Runner/Assets.xcassets"

struct Icon {
  let master: String
  let iosSet: String
  let androidName: String
  /// How much of the drawing Android's 108 dp layer shows. Bigger zooms out, which keeps the marks
  /// inside the circle that Android may crop to.
  let adaptiveFrame: Int
}

let icons = [
  Icon(master: "zoom", iosSet: "AppIcon", androidName: "ic_launcher", adaptiveFrame: 1828),
  Icon(master: "pop", iosSet: "AppIconPop", androidName: "ic_launcher_pop", adaptiveFrame: 1920),
  Icon(master: "board", iosSet: "AppIconBoard", androidName: "ic_launcher_board", adaptiveFrame: 1820),
]

func write(_ data: Data, to path: String) throws {
  let url = URL(fileURLWithPath: path)
  try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
  try data.write(to: url)
}

/// Draws without an alpha channel, because the App Store rejects icons that have one.
func render(_ svg: String, pixels: Int, to path: String) throws {
  let context = CGContext(
    data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
  context.interpolationQuality = .high
  NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
  NSImage(data: Data(svg.utf8))!.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
  let png = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
  try write(png, to: path)
}

for icon in icons {
  let svg = try String(contentsOfFile: "assets/icon/\(icon.master).svg", encoding: .utf8)
  let frame = "viewBox=\"0 0 1024 1024\""
  precondition(svg.contains(frame), "\(icon.master).svg must use \(frame)")
  let offset = (1024 - icon.adaptiveFrame) / 2
  let adaptive = svg.replacingOccurrences(
    of: frame,
    with: "width=\"1024\" height=\"1024\" viewBox=\"\(offset) \(offset) \(icon.adaptiveFrame) \(icon.adaptiveFrame)\"")

  let set = "\(iosCatalog)/\(icon.iosSet).appiconset"
  try render(svg, pixels: 1024, to: "\(set)/icon.png")
  let contents = """
    {
      "images" : [
        { "filename" : "icon.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" }
      ],
      "info" : { "author" : "xcode", "version" : 1 }
    }

    """
  try write(Data(contents.utf8), to: "\(set)/Contents.json")

  for (density, pixels) in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)] {
    try render(svg, pixels: pixels, to: "\(androidRes)/mipmap-\(density)/\(icon.androidName).png")
    try render(
      adaptive, pixels: pixels * 9 / 4, to: "\(androidRes)/drawable-\(density)/\(icon.androidName)_foreground.png")
  }
  let xml = """
    <?xml version="1.0" encoding="utf-8"?>
    <!-- Written by tool/build_icons.swift -->
    <adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
      <background android:drawable="@color/ic_launcher_background"/>
      <foreground android:drawable="@drawable/\(icon.androidName)_foreground"/>
    </adaptive-icon>

    """
  try write(Data(xml.utf8), to: "\(androidRes)/mipmap-anydpi-v26/\(icon.androidName).xml")
}
