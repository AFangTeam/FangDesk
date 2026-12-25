import AppKit
import ImageIO

enum Pattern: String, Codable, CaseIterable {
  case plain, waves, ridges, orbit, stars
}
struct StyleSpec: Codable, Equatable {
  var paper: [String]?
  var ink: String?
  var accent: String?
  var pattern: Pattern?
  var symbol: String?
  var images: [String]?
  var crop: [Double]?
  var opacity: Double?
  var side: CardSide?
  var size: CardSize?
}
extension Item {
  var styleKey: String {
    switch self {
    case .picture: return "photo"
    case .months: return "calendar"
    case .wishes: return "wishes"
    case .hour: return "hour"
    case .progress: return "year"
    case .summit: return "sky"
    case .resume: return "resume"
    case .rest: return "rest"
    case .water: return "water"
    case .palette: return "palette"
    case .habit: return "habit"
    case .milestone: return "milestone"
    }
  }
  var styleSizes: [CardSize] {
    switch self {
    case .picture: return [.small, .medium, .large]
    case .months, .wishes, .resume, .rest, .water, .palette, .habit, .milestone: return [.small, .medium]
    case .progress: return [.large]
    case .hour: return [.medium]
    case .summit: return []
    }
  }
}
struct LookSpec: Codable, Equatable {
  var version = 1
  var widgets = [String: StyleSpec]()
  var motif: Motif?
  var skyLines: [[[Double]]]?
  static func parse(_ data: Data) throws -> Self {
    let result = try JSONDecoder().decode(Self.self, from: data)
    let keys: Set<String> = [
      "paper", "ink", "accent", "pattern", "symbol", "images", "crop", "opacity", "side", "size",
    ]
    guard let raw = try JSONSerialization.jsonObject(with: data) as? [String: Any],
      Set(raw.keys).isSubset(of: ["version", "widgets", "motif", "skyLines"]), result.version == 1,
      !(raw["skyLines"] is NSNull), result.skyLines.map({ SkyField.valid($0) }) ?? true,
      !(raw["motif"] is NSNull), result.motif.map({ Motif.publicSet.contains($0) }) ?? true,
      let dict = raw["widgets"] as? [String: [String: Any]],
      dict.values.allSatisfy({ Set($0.keys).isSubset(of: keys) && !$0.values.contains(where: { $0 is NSNull }) }
      )
    else { throw SetupIssue(L10n.text("请检查 Theme.json 的版本和字段。")) }
    func hex(_ s: String) -> Bool {
      s.count == 7 && s.range(of: "^#[0-9a-fA-F]{6}$", options: .regularExpression) != nil
    }
    for (name, style) in result.widgets {
      let files = style.images ?? []
      guard let item = Item.allCases.first(where: { $0.styleKey == name }), item != .summit,
        style.paper.map({ $0.count == 2 && $0.allSatisfy(hex) }) ?? true,
        style.ink.map(hex) ?? true, style.accent.map(hex) ?? true,
        style.crop.map({ $0.count == 2 && $0.allSatisfy({ (0...1).contains($0) }) }) ?? true,
        style.opacity.map({ (0...1).contains($0) }) ?? true,
        style.size.map({ item.styleSizes.contains($0) }) ?? true,
        style.symbol.map({ $0.range(of: #"^[a-z0-9.]{1,64}\z"#, options: .regularExpression) != nil }) ?? true,
        files.count <= (item == .picture ? 5 : 1),
        Set(files).count == files.count,
        files.allSatisfy({
          $0.range(of: #"^[A-Za-z0-9_-]{1,64}\.(jpg|jpeg|png|heic|webp)\z"#, options: .regularExpression) != nil
        })
      else { throw SetupIssue(L10n.text("请检查原生卡片的名字、尺寸、颜色或本机背景图。")) }
    }
    return result
  }
}
@MainActor struct WidgetLook {
  let spec: StyleSpec
  let pictures: [NSImage]
  let paper: [NSColor]
  let ink, accent: NSColor
  var quiet: NSColor { ink.withAlphaComponent(0.68) }
  var line: NSColor { ink.withAlphaComponent(0.15) }
  var inverse: NSColor { Self.contrast(on: accent) }
  static func luminance(_ c: NSColor) -> Double {
    let rgb = c.usingColorSpace(.sRGB)!
    func channel(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
    return 0.2126 * channel(rgb.redComponent) + 0.7152 * channel(rgb.greenComponent) + 0.0722
      * channel(rgb.blueComponent)
  }
  static func contrast(on c: NSColor) -> NSColor { luminance(c) > 0.179 ? color(0x101320) : color(0xfffdf6) }
  static func readable(_ preferred: NSColor, on c: NSColor, minimum: Double) -> NSColor {
    let a = luminance(preferred)
    let b = luminance(c)
    return (max(a, b) + 0.05) / (min(a, b) + 0.05) >= minimum ? preferred : contrast(on: c)
  }
  init(_ spec: StyleSpec, images: [NSImage], palette: DeskTheme) {
    self.spec = spec
    self.pictures = images
    func hex(_ s: String) -> NSColor { color(Int(s.dropFirst(), radix: 16) ?? 0) }
    let p = spec.paper?.map(hex) ?? palette.paper.map { color($0) }
    let a = spec.ink.map(hex) ?? color(palette.foreground)
    let b = spec.accent.map(hex) ?? color(palette.accent)
    let base = p[0].blended(withFraction: 0.35, of: p[1])!
    self.paper = p
    self.ink = Self.readable(a, on: base, minimum: 4.5)
    self.accent = Self.readable(b, on: base, minimum: 3.0)
  }
  func drawImage(_ image: NSImage, in bounds: Box, fraction: Double) {
    let center = spec.crop ?? [0.5, 0.5]
    let s = image.size
    let k = max(bounds.width / s.width, bounds.height / s.height)
    let w = s.width * k
    let h = s.height * k
    let box = Box(
      x: bounds.minX + (bounds.width - w) * center[0], y: bounds.minY + (bounds.height - h) * center[1],
      width: w, height: h)
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSBezierPath(rect: bounds).addClip()
    image.draw(
      in: box, from: .zero, operation: .sourceOver, fraction: fraction, respectFlipped: true,
      hints: [.interpolation: NSImageInterpolation.high.rawValue])
  }
  func draw(_ bounds: Box, item: Item) {
    wash(bounds, paper[0], paper[1], 65)
    if let image = pictures.first { drawImage(image, in: bounds, fraction: spec.opacity ?? 0.67) }
    let w = bounds.width
    let h = bounds.height
    let x = (item == .wishes || item == .months) && w > 200 ? 56.0 : w - 70
    let y = h - 58
    NSGraphicsContext.saveGraphicsState()
    let narrow = w > 200 && (item == .months || item == .wishes)
    if narrow { NSBezierPath(rect: Box(x: 0, y: 0, width: item == .months ? 119 : 114, height: h)).addClip() }
    let kind = spec.pattern ?? .plain
    switch kind {
    case .plain: break
    case .orbit:
      let glow = NSGradient(
        colors: [accent.withAlphaComponent(0.11), accent.withAlphaComponent(0)],
        atLocations: [0, 1], colorSpace: .sRGB)!
      glow.draw(fromCenter: Pt(x: x, y: y), radius: 0, toCenter: Pt(x: x, y: y), radius: 74, options: [])
      for i in 0...5 {
        let r = 18 + CGFloat(i) * 14
        let p = NSBezierPath(ovalIn: Box(x: x - r, y: y - r * 0.54, width: r * 2, height: r * 1.08))
        var transform = AffineTransform()
        transform.translate(x: x, y: y)
        transform.rotate(byDegrees: -28)
        transform.translate(x: -x, y: -y)
        p.transform(using: transform)
        accent.withAlphaComponent(0.20 - Double(i) * 0.026).setStroke()
        p.lineWidth = i == 1 ? 1.15 : 0.75
        p.stroke()
      }
    case .stars:
      for i in 0..<32 {
        let a = Double(i * 97 % 347) / 347 * w
        let b = Double(i * 57 % 163) / 163 * h
        let size = i % 9 == 0 ? 1.6 : 0.75
        accent.withAlphaComponent(i % 9 == 0 ? 0.42 : 0.20).setFill()
        NSBezierPath(ovalIn: Box(x: a, y: b, width: size * 2, height: size * 2)).fill()
        if i % 15 == 0 { FocusArt.emblemSmall(Pt(x: a, y: b), size: 4.5, paint: accent.withAlphaComponent(0.32)) }
      }
    case .waves, .ridges:
      for i in 0..<4 {
        let path = NSBezierPath()
        let a = Double(i)
        path.move(to: Pt(x: 0, y: h))
        for n in 0...112 {
          let u = Double(n) / 112
          let wave = sin(5.2 * u + 0.55 * a) + 0.5 * sin(9 * u + 0.8 * a)
          let edge =
            kind == .ridges
            ? 8.5 * abs(sin(9 * u + 1.8 * a)) + 3.5 * abs(cos(24 * u + 2.4 * a)) : 0
          path.line(to: Pt(x: w * u, y: h - 46 + 11 * a + wave * 7.5 - edge))
        }
        path.line(to: Pt(x: w, y: h))
        path.close()
        accent.withAlphaComponent(0.05 + 0.026 * a).setFill()
        path.fill()
      }
    }
    if let icon = spec.symbol { glyph(icon, x, y, min(32, h * 0.20), accent.withAlphaComponent(0.46)) }
    NSGraphicsContext.restoreGraphicsState()
    // Keep artwork open at the bottom/side and reserve quiet paper for small type.
    let dark = Self.luminance(ink) > 0.45
    let veil = dark ? color(0x090f1f) : color(0xfffdf6)
    let textPaper = paper[0].blended(withFraction: 0.19, of: veil)!
    if !pictures.isEmpty || (Self.luminance(paper[0]) > 0.35) != (Self.luminance(paper[1]) > 0.35) {
      if item == .wishes || item == .months {
        fill(bounds, textPaper.withAlphaComponent(w > 200 ? 0.52 : 0.80), 0)
        if w > 200 { fill(Box(x: 117, y: 0, width: w - 117, height: h), textPaper.withAlphaComponent(0.58), 0) }
      } else {
        let stop = item == .hour ? 0.43 : 0.72
        NSGradient(
          colors: [
            textPaper.withAlphaComponent(0.92), textPaper.withAlphaComponent(0.76),
            textPaper.withAlphaComponent(0.01),
          ],
          atLocations: [0, stop, 1], colorSpace: .deviceRGB)?.draw(in: bounds, angle: 90)
      }
    }
    Landscape.texture(0.09)
  }
}
extension FocusArt {
  static func emblemSmall(_ point: Pt, size: CGFloat, paint: NSColor) {
    let p = NSBezierPath()
    for i in 0..<8 {
      let a = Double(i) * Double.pi / 4
      let r = i % 2 == 0 ? size : size * 0.24
      let q = Pt(x: point.x + cos(a) * r, y: point.y + sin(a) * r)
      if i == 0 { p.move(to: q) } else { p.line(to: q) }
    }
    p.close()
    paint.setFill()
    p.fill()
  }
}

/// Immutable revisions sit outside the app bundle. A corrupt candidate never
/// replaces the retained in-memory rendering, or changes any interaction state.
@MainActor struct Looks {
  var spec = LookSpec()
  var assets = [String: NSImage]()
  var root: URL?
  static var current = Looks()
  nonisolated static func readImage(_ url: URL) throws -> NSImage {
    let data = try FD.read(url, maxBytes: 12 * 1024 * 1024)
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
      let kind = CGImageSourceGetType(source) as String?,
      ["public.jpeg", "public.png", "public.heic", "org.webmproject.webp"].contains(kind),
      let values = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any],
      let w = values[kCGImagePropertyPixelWidth as String] as? Int,
      let h = values[kCGImagePropertyPixelHeight as String] as? Int,
      w > 0, h > 0, w <= 16000, h <= 16000, w * h <= 48_000_000,
      let image = CGImageSourceCreateThumbnailAtIndex(
        source, 0,
        [
          kCGImageSourceShouldCacheImmediately: true,
          kCGImageSourceCreateThumbnailFromImageAlways: true,
          kCGImageSourceCreateThumbnailWithTransform: true,
          kCGImageSourceThumbnailMaxPixelSize: 1280,
        ] as CFDictionary)
    else { throw SetupIssue(L10n.text("背景图请用不超过 12 MiB、4800 万像素的 JPG、PNG、HEIC 或 WebP 照片。")) }
    return NSImage(cgImage: image, size: CGSize(width: image.width, height: image.height))
  }
  static func load(_ directory: URL, allowMissing: Bool = false) throws -> Self {
    let file = directory.appendingPathComponent("Theme.json")
    guard FD.isFolder(directory) else { throw SetupIssue(L10n.text("主题目录不可用。")) }
    if allowMissing && !Organizer.exists(file) { return Looks(root: directory) }
    let spec = try LookSpec.parse(FD.read(file, maxBytes: 65536))
    let folder = directory.appendingPathComponent("Backgrounds")
    var assets = [String: NSImage]()
    for style in spec.widgets.values {
      for image in style.images ?? [] where assets[image] == nil {
        guard FD.isFolder(folder) else { throw SetupIssue(L10n.text("找不到本机背景图目录。")) }
        assets[image] = try readImage(folder.appendingPathComponent(image))
      }
    }
    return Looks(spec: spec, assets: assets, root: directory)
  }
  static func style(_ item: Item) -> WidgetLook? {
    let palette = DeskTheme.current
    var spec = current.spec.widgets[item.styleKey]
    if spec == nil && palette != .original && item != .picture && item != .summit {
      if item.utility { return WidgetLook(StyleSpec(pattern: .plain), images: [], palette: palette) }
      spec = StyleSpec(pattern: item == .progress ? .ridges : item == .months ? .orbit : .waves)
    }
    guard let spec else { return nil }
    return WidgetLook(spec, images: (spec.images ?? []).compactMap { current.assets[$0] }, palette: palette)
  }
}
