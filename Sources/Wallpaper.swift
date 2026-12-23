import AppKit
import ImageIO
import Vision

/// All coordinates are in points from the top left of the primary screen.
/// Only this small in-memory raster is scored. No screenshot, network or photo library.
struct SkySample {
  let width: Int, height: Int
  let rgba: [UInt8]
  let faces: [Box]
  let subject: Box?
  let sceneHints: Set<String>
  init?(_ url: URL, canvas: CGSize, detectFaces: Bool = true) {
    guard url.isFileURL, canvas.width > 0, canvas.height > 0,
      let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      let image = CGImageSourceCreateThumbnailAtIndex(
        source, 0,
        [
          kCGImageSourceCreateThumbnailFromImageAlways: true,
          kCGImageSourceCreateThumbnailWithTransform: true,
          kCGImageSourceThumbnailMaxPixelSize: 768,
        ] as CFDictionary)
    else { return nil }
    let w = 216
    let h = max(48, min(320, Int(216 * canvas.height / canvas.width)))
    let scale = max(CGFloat(w) / CGFloat(image.width), CGFloat(h) / CGFloat(image.height))
    let crop = Box(
      x: (CGFloat(w) - CGFloat(image.width) * scale) / 2, y: (CGFloat(h) - CGFloat(image.height) * scale) / 2,
      width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
    var bytes = [UInt8](repeating: 0, count: w * h * 4)
    let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
      guard
        let ctx = CGContext(
          data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
          space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
      else { return false }
      ctx.interpolationQuality = .medium
      ctx.draw(image, in: crop)
      return true
    }
    guard drawn else { return nil }
    width = w
    height = h
    rgba = bytes
    func inCanvas(_ b: CGRect) -> Box {
      Box(
        x: (crop.minX + b.minX * crop.width) / CGFloat(w),
        y: (crop.minY + (1 - b.maxY) * crop.height) / CGFloat(h),
        width: b.width * crop.width / CGFloat(w), height: b.height * crop.height / CGFloat(h))
    }
    var boxes = [Box]()
    var focus: Box?
    var hints = Set<String>()
    if detectFaces {
      let request = VNDetectFaceRectanglesRequest()
      let handler = VNImageRequestHandler(cgImage: image)
      try? handler.perform([request])
      boxes = (request.results ?? []).map { inCanvas($0.boundingBox) }
      // Keep only coarse landscape cues in memory. A failed optional request
      // still leaves face avoidance, brightness and texture scoring available.
      let classify = VNClassifyImageRequest()
      let attention = VNGenerateAttentionBasedSaliencyImageRequest()
      try? handler.perform([classify, attention])
      if let region = attention.results?.first?.salientObjects?.first {
        focus = inCanvas(region.boundingBox)
      }
      let allowed: Set<String> = [
        "sky", "blue_sky", "cityscape", "skyscraper", "fire", "lava",
        "night", "night_sky", "stars", "sunset_sunrise", "mountain", "forest", "waterfall", "ocean",
      ]
      hints = Set(
        (classify.results ?? []).filter {
          $0.confidence >= 0.38 && allowed.contains($0.identifier)
        }.map { $0.identifier })
    }
    faces = boxes
    subject = focus
    sceneHints = hints
  }
  struct Stats {
    let r: Double, g: Double, b: Double, texture: Double
    var brightness: Double { 0.213 * r + 0.715 * g + 0.072 * b }
  }
  func measure(_ rect: Box) -> Stats {
    let x1 = max(0, min(width - 1, Int(rect.minX * CGFloat(width))))
    let y1 = max(0, min(height - 1, Int(rect.minY * CGFloat(height))))
    let x2 = min(width, max(x1 + 1, Int(rect.maxX * CGFloat(width))))
    let y2 = min(height, max(y1 + 1, Int(rect.maxY * CGFloat(height))))
    var r = 0.0
    var g = 0.0
    var b = 0.0
    var squares = 0.0
    var edges = 0.0
    for y in y1..<y2 {
      var last = 0.0
      for x in x1..<x2 {
        let i = (y * width + x) * 4
        let red = Double(rgba[i]) / 255
        let green = Double(rgba[i + 1]) / 255
        let blue = Double(rgba[i + 2]) / 255
        let l = 0.213 * red + 0.715 * green + 0.072 * blue
        r += red
        g += green
        b += blue
        squares += l * l
        if x > x1 { edges += abs(l - last) }
        last = l
      }
    }
    let n = Double((x2 - x1) * (y2 - y1))
    let avg = (0.213 * r + 0.715 * g + 0.072 * b) / n
    return Stats(r: r / n, g: g / n, b: b / n, texture: sqrt(max(0, squares / n - avg * avg)) + edges * 2 / n)
  }
}

struct Composition {
  let frame: Box
  let motif: Motif
  let dark: Bool
  let analyzed: Bool
  let ridge: Bool
  let palette: [Int]
  static func build(size: CGSize, plan: DeskPlan, original: Bool, sample: SkySample?, obstacles: [Box] = [])
    -> Composition
  {
    let input = plan.motif ?? .auto
    let colors = (plan.colors ?? []).compactMap { Int($0.dropFirst(), radix: 16) }
    let regular = Ridge.frame(size)
    if original && (input == .auto || input == .sun) && plan.placement == nil && regular.minY >= 38
      && regular.maxY < size.height - 20
    {
      return Composition(
        frame: regular, motif: .sun, dark: false, analyzed: false, ridge: true, palette: colors)
    }
    let k = max(0.5, min(size.width / 1536, size.height / 990, 1.6))
    let anchor = plan.placement ?? [0.5, 0.388]
    var best = Double.infinity
    var result = Box.zero
    var chosen: SkySample.Stats?
    var label: SkySample.Stats?
    let width = size.width
    let height = size.height
    for dx in [0.0, -0.042, 0.042, -0.084, 0.084, -0.128, 0.128, -0.16, 0.16] {
      for dy in [0.0, -0.035, 0.035, -0.07, 0.07] {
        let u = anchor[0] + dx
        let v = anchor[1] + dy
        if !(0.33...0.67).contains(u) || !(0.30...0.48).contains(v) { continue }
        let rect = Box(
          x: round(u * width - 172 * k), y: max(48, round(v * height - 222 * k)), width: 344 * k,
          height: 344 * k)
        let area = Box(
          x: rect.minX / width, y: rect.minY / height, width: rect.width / width, height: rect.height / height)
        let text = Box(
          x: area.minX + 0.07 * area.width, y: area.minY, width: area.width * 0.86, height: area.height * 0.4)
        let shape = Box(
          x: area.minX + 0.24 * area.width, y: area.minY + area.height * 0.4, width: area.width * 0.52,
          height: area.height * 0.54)
        let a = sample?.measure(shape)
        let b = sample?.measure(text)
        func overlap(_ a: Box, _ b: Box) -> CGFloat {
          let part = a.intersection(b)
          guard !part.isNull else { return 0 }
          return part.width * part.height / max(0.0001, a.width * a.height)
        }
        let faceCost = (sample?.faces ?? []).reduce(0.0) { cost, face in
          let bounds = face.insetBy(dx: -0.018, dy: -0.018)
          return cost + overlap(shape, bounds) * 18 + overlap(text, bounds) * 12
            + (bounds.intersects(area) ? 0.8 : 0)
        }
        let subjectCost = sample?.subject.map { overlap(shape, $0) * 0.7 + overlap(text, $0) * 0.4 } ?? 0
        let blocked = obstacles.contains { $0.intersects(rect) }
        let distance = (abs(dx) + abs(dy) * 1.3) * (plan.placement == nil ? 0.56 : 3.8)
        let cost =
          (a?.texture ?? 0) * 0.8 + (b?.texture ?? 0) + distance + faceCost + subjectCost + (blocked ? 20 : 0)
        if cost < best {
          best = cost
          result = rect
          chosen = a
          label = b
        }
      }
    }
    var motif = input
    if motif == .auto {
      if let c = chosen {
        let hints = sample?.sceneHints ?? []
        if !hints.isDisjoint(with: ["stars", "night_sky"]) {
          motif = .constellation
        } else if !hints.isDisjoint(with: ["fire", "lava"]) {
          motif = .lantern
        } else if !hints.isDisjoint(with: ["cityscape", "skyscraper", "night"]) {
          motif = c.brightness < 0.36 ? .lantern : .moon
        } else if hints.contains("sunset_sunrise") {
          motif = .sun
        } else if c.brightness < 0.25 {
          motif = c.b > c.r ? .moon : .lantern
        } else if !hints.isDisjoint(with: ["forest", "waterfall", "ocean"]) {
          motif = .kite
        } else if hints.contains("mountain") && hints.contains("sky") {
          motif = .sun
        } else if c.g > c.r + 0.06 && c.g > c.b {
          motif = .kite
        } else if c.b > c.r + 0.065 {
          motif = c.brightness > 0.64 ? .kite : .moon
        } else if c.brightness > 0.83 {
          motif = .kite
        } else {
          motif = .sun
        }
      } else {
        motif = .constellation
      }
    }
    let dark = (label?.brightness ?? 0.3) < 0.57
    return Composition(
      frame: result, motif: motif, dark: dark, analyzed: sample != nil, ridge: false, palette: colors)
  }
}

@MainActor final class DesktopScene {
  private var layer: NSPanel?
  var source: URL?
  var current: Composition?

  var covered: Bool { layer?.isVisible == true }
  #if FD_TEST
    var sampleWallpaper: URL?
  #endif
  var file: URL? {
    #if FD_TEST
      if let sampleWallpaper { return sampleWallpaper }
    #endif
    guard let screen = NSScreen.screens.first, let url = NSWorkspace.shared.desktopImageURL(for: screen),
      url.isFileURL, (url.host ?? "").isEmpty || url.host == "localhost"
    else { return nil }
    return url
  }
  func refresh(_ plan: DeskPlan, obstacles: [Box]) -> Composition? {
    guard let screen = NSScreen.screens.first else { return nil }
    let mountain = plan.wallpaper == .mountain
    let url = mountain ? resource("simon-berger-twukN12EN7c-unsplash", "jpg") : file
    let size = screen.frame.size
    source = url
    // A desktop layer avoids replacing dynamic wallpapers or losing per-Space settings.
    if mountain {
      let win =
        layer
        ?? NSPanel(
          contentRect: screen.frame, styleMask: [.nonactivatingPanel, .borderless], backing: .buffered,
          defer: false)
      win.setFrame(screen.frame, display: false)
      win.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)
      win.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
      win.hidesOnDeactivate = false
      win.hasShadow = false
      win.ignoresMouseEvents = true
      win.isReleasedWhenClosed = false
      win.animationBehavior = .none
      let view = MountainPhoto(frame: Box(origin: .zero, size: size))
      win.contentView = view
      win.orderFrontRegardless()
      layer = win
    } else {
      layer?.orderOut(nil)
      layer = nil
    }
    let original = mountain || url?.lastPathComponent == FocusArt.landscape
    let sampled: SkySample? =
      original && (plan.motif == nil || plan.motif == .auto || plan.motif == .sun)
      ? nil : url.flatMap { SkySample($0, canvas: size) }
    DeskTheme.current = DeskTheme.derive(sampled, isMountain: original || plan.version == 1)
    current = Composition.build(
      size: size, plan: plan, original: original, sample: sampled, obstacles: obstacles)
    return current
  }
  func stop() {
    layer?.orderOut(nil)
    layer = nil
  }
}

final class MountainPhoto: NSView {
  let image = NSImage(contentsOf: resource("simon-berger-twukN12EN7c-unsplash", "jpg"))!
  override func draw(_ dirtyRect: NSRect) {
    let s = image.size
    let k = max(bounds.width / s.width, bounds.height / s.height)
    let dest = Box(
      x: bounds.midX - s.width * k / 2, y: bounds.midY - s.height * k / 2, width: s.width * k,
      height: s.height * k)
    image.draw(
      in: dest, from: .zero, operation: .copy, fraction: 1, respectFlipped: true,
      hints: [.interpolation: NSImageInterpolation.high.rawValue])
  }
}
