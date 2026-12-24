import AppKit
import ImageIO
import Vision

/// All coordinates are in points from the top left of the primary screen.
/// Only this small in-memory raster is scored. No screenshot, network or photo library.
struct SkySample {
  let width: Int, height: Int
  let rgba: [UInt8]
  var faces: [Box]
  var subject: Box?
  var sceneHints: Set<String>
  var skyline: Skyline?
  var hasBrightSource = false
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
    let h = max(48, min(432, Int(216 * canvas.height / canvas.width)))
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
        "moon", "sun", "snow", "lake", "beach", "river", "night", "night_sky", "stars", "sunset_sunrise",
        "mountain", "forest", "waterfall", "ocean",
      ]
      hints = Set(
        (classify.results ?? []).filter {
          $0.confidence >= 0.38 && allowed.contains($0.identifier)
        }.map { $0.identifier })
    }
    faces = boxes
    subject = focus
    sceneHints = hints
    if hints.contains("mountain") && !hints.isDisjoint(with: ["sky", "blue_sky", "sunset_sunrise"])
      && boxes.isEmpty
    {
      // Decode more pixels only for a possible silhouette.
      let detailed = CGImageSourceCreateThumbnailAtIndex(
        source, 0,
        [
          kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
          kCGImageSourceThumbnailMaxPixelSize: 2048,
        ] as CFDictionary)
      skyline = Skyline.detect(detailed ?? image, screen: canvas, scale: Composition.scale(canvas))
    }
    hasBrightSource = hints.contains("moon") || hints.contains("sun") || brightSource()
    if !hasBrightSource && boxes.isEmpty
      && hints.isDisjoint(with: [
        "cityscape", "skyscraper", "fire", "lava", "forest", "waterfall", "ocean", "beach", "river", "lake",
      ])
    {
      let stars = starField(source, canvas: canvas)
      if stars >= 8 { sceneHints.insert("night_sky") }
      if stars >= 40 { sceneHints.insert("stars") }
    }
  }

  // Classifiers can miss illustrated skies. Require a quiet cool field and
  // isolated points distributed across it. A dark or blue wash alone is never night.
  private func starField(_ source: CGImageSource, canvas: CGSize) -> Int {
    let high = measure(Box(x: 0.12, y: 0.06, width: 0.76, height: 0.12))
    let low = measure(Box(x: 0.12, y: 0.25, width: 0.76, height: 0.11))
    guard high.brightness < 0.335, low.brightness < 0.445, high.b - high.r > 0.036,
      low.b - low.r > 0.032, high.texture < 0.090, low.texture < 0.100,
      low.brightness + 0.04 > high.brightness
    else { return 0 }
    // Preserve tiny stars by using one larger local thumbnail only for calm,
    // dark skies. Work in grayscale and discard the temporary pixels.
    guard
      let image = CGImageSourceCreateThumbnailAtIndex(
        source, 0,
        [
          kCGImageSourceCreateThumbnailFromImageAlways: true,
          kCGImageSourceCreateThumbnailWithTransform: true,
          kCGImageSourceThumbnailMaxPixelSize: 1536,
        ] as CFDictionary)
    else { return 0 }
    let w = width * 6
    let h = height * 6
    let k = max(canvas.width / CGFloat(image.width), canvas.height / CGFloat(image.height))
    let dw = CGFloat(image.width) * k * CGFloat(w) / canvas.width
    let dh = CGFloat(image.height) * k * CGFloat(h) / canvas.height
    let crop = Box(x: (CGFloat(w) - dw) / 2, y: (CGFloat(h) - dh) / 2, width: dw, height: dh)
    var gray = [UInt8](repeating: 0, count: w * h)
    let ok = gray.withUnsafeMutableBytes { memory -> Bool in
      guard
        let context = CGContext(
          data: memory.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
          space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
      else { return false }
      context.interpolationQuality = .medium
      context.draw(image, in: crop)
      return true
    }
    guard ok else { return 0 }
    var counts = [Int](repeating: 0, count: 8)
    var found = 0
    let lowEdge = h * 35 / 100
    for y in max(5, h / 25)..<lowEdge {
      for x in 96..<(w - 96) {
        let idx = y * w + x
        let center = Int(gray[idx])
        guard center > Int(gray[idx - 3]) + 14, gray[idx] > gray[idx - 1], gray[idx] >= gray[idx + 1],
          gray[idx] > gray[idx - w], gray[idx] >= gray[idx + w]
        else { continue }
        let sides = [Int(gray[idx - 3]), Int(gray[idx + 3]), Int(gray[idx - w * 3]), Int(gray[idx + w * 3])]
        guard let base = sides.max(), let floor = sides.min(), center > base + 14, base - floor < 13 else {
          continue
        }
        let cell = x * 4 / w + (y > h * 19 / 100 ? 4 : 0)
        counts[cell] += 1
        found += 1
      }
    }
    guard counts.filter({ $0 > 0 }).count >= 5, found < 750 else { return 0 }
    return found
  }

  // Protect a sun or moon already in the photo. Look for a compact hot area
  // surrounded by a materially darker sky, excluding border highlights.
  func brightSource() -> Bool {
    guard height > 18 else { return false }
    func light(_ x: Int, _ y: Int) -> Int {
      let i = (y * width + x) * 4
      return (Int(rgba[i]) * 2 + Int(rgba[i + 1]) * 5 + Int(rgba[i + 2])) / 8
    }
    let r = min(15, max(4, height / 16))
    let radii = [max(3, r / 2), r, 2 * r, 4 * r]
    for y in 3..<(height / 2) {
      for x in 3..<(width - 3) where light(x, y) > 237 && light(x + 1, y) > 230 && light(x, y + 1) > 230 {
        for d in radii where d <= x && d <= y && x + d < width && y + d < height {
          let widest = max(light(x - d, y), light(x + d, y), light(x, y - d), light(x, y + d))
          if widest < 214 { return true }
        }
      }
    }
    return false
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

@MainActor final class DesktopScene {
  private(set) var layer: NSPanel?
  private var isMountain = false
  private var retained: URL?
  private var captured = false
  var browse: ((Int, NSView) -> Void)?
  var onTarget: Bool { layer?.isOnActiveSpace ?? true }
  var isolated: Bool { layer?.level == DesktopLevel.backdrop && layer?.isVisible == true }
  private(set) var buttons = [NSPanel]()
  private(set) var shelfAnchors = [Pt]()
  var shelfBoxes: [Box] { buttons.filter(\.isVisible).map { Place.flip($0.frame) } }
  var shelfCount: Int { shelfBoxes.count }
  var wallpaperReadable: Bool { file.flatMap { NSImage(contentsOf: $0) }?.isValid == true }
  func captureSource() {
    guard !captured else { return }
    retained = file
    captured = true
  }
  var source: URL?
  var current: Composition?

  var covered: Bool { isMountain && layer?.isVisible == true }
  #if FD_TEST
    var sampleWallpaper: URL?
  #endif
  var file: URL? {
    if captured { return retained }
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
    let separate = plan.version == 2
    if separate && plan.wallpaper == .keep { captureSource() }
    let mountain = plan.wallpaper == .mountain
    isMountain = mountain
    let url =
      mountain
      ? resource("simon-berger-twukN12EN7c-unsplash", "jpg")
      : plan.wallpaper == .image ? FD.directory.appendingPathComponent("Wallpaper.image") : file
    let size = screen.frame.size
    source = url
    // A desktop layer avoids replacing dynamic wallpapers or losing per-Space settings.
    let original = mountain || url?.lastPathComponent == FocusArt.landscape
    let sampled: SkySample? = original ? nil : url.flatMap { SkySample($0, canvas: size) }
    DeskTheme.current = DeskTheme.derive(sampled, isMountain: original || plan.version == 1)
    if mountain || separate {
      let win =
        layer
        ?? NSPanel(
          contentRect: screen.frame, styleMask: [.nonactivatingPanel, .borderless], backing: .buffered,
          defer: false)
      win.setFrame(screen.frame, display: false)
      win.level =
        separate
        ? DesktopLevel.backdrop : NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)
      win.collectionBehavior = [.stationary, .ignoresCycle]
      win.hidesOnDeactivate = false
      win.hasShadow = false
      // A full-screen click target can swallow a native widget even with a transparent background.
      win.ignoresMouseEvents = true
      let passthrough = plan.wallpaper == .keep && (plan.destination != .new || !wallpaperReadable)
      win.isOpaque = !passthrough
      win.backgroundColor = .clear
      win.isReleasedWhenClosed = false
      win.animationBehavior = .none
      let view = MountainPhoto(frame: Box(origin: .zero, size: size))
      view.transparent = passthrough
      view.image = passthrough ? nil : url.flatMap { NSImage(contentsOf: $0) }
      win.contentView = view
      if !win.isVisible { win.orderFrontRegardless() }
      layer = win
    } else {
      layer?.orderOut(nil)
      layer = nil
    }
    let guide = Guides.current
    var scene = Composition.build(
      size: size, plan: plan, original: original, sample: sampled,
      obstacles: obstacles, safe: guide.safe)
    if plan.showSky {
      scene = scene.fitting(guide, avoiding: obstacles)
    }
    current = scene
    let axis =
      plan.showSky && guide.safe.contains(scene.frame) && Place.fits(scene.frame, obstacles, 4)
      ? [scene.frame] : []
    let folders = plan.folders ?? []
    shelfAnchors = folders.count == 4 ? guide.folderLine(avoiding: obstacles + axis) : []
    configureButtons(folders)
    return current
  }

  private func configureButtons(_ specs: [FolderSpec]) {
    // Only these four small windows can receive shelf clicks. Empty space belongs to macOS.
    while buttons.count > shelfAnchors.count { buttons.removeLast().orderOut(nil) }
    for i in shelfAnchors.indices {
      let rect = Place.flip(ShelfItem.box(shelfAnchors, i))
      let panel: NSPanel
      if i < buttons.count {
        panel = buttons[i]
        panel.setFrame(rect, display: false)
      } else {
        panel = NSPanel(
          contentRect: rect, styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: false)
        panel.level = DesktopLevel.tile
        panel.collectionBehavior = [.stationary, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.isReleasedWhenClosed = false
        panel.hasShadow = false
        panel.backgroundColor = .clear
        panel.animationBehavior = .none
        buttons.append(panel)
      }
      let folder = specs[i]
      let button = ShelfItem(frame: Box(origin: .zero, size: rect.size))
      button.icon = FolderArt.make(i, folder: folder, theme: DeskTheme.current)
      button.name = folder.name
      button.setAccessibilityElement(true)
      button.setAccessibilityRole(.button)
      let label = folder.shortcut == nil ? "查看分类" : "在访达打开"
      button.setAccessibilityLabel(folder.name + "，" + label)
      button.toolTip = folder.name + " · " + label
      button.open = { [weak self, weak button] in if let button { self?.browse?(i, button) } }
      panel.contentView = button
      if !panel.isVisible { panel.orderFrontRegardless() }
    }
  }
  func stop() {
    buttons.forEach { $0.orderOut(nil) }
    buttons.removeAll()
    shelfAnchors = []
    layer?.orderOut(nil)
    layer = nil
  }
}

final class MountainPhoto: NSView {
  var image: NSImage?
  var transparent = false
  override var isFlipped: Bool { true }
  override var isOpaque: Bool { !transparent }
  override func draw(_ dirtyRect: NSRect) {
    guard !transparent else { return }
    NSGradient(starting: color(0x344858), ending: color(0x1d2234))?.draw(in: bounds, angle: 90)
    guard let image, image.isValid, image.size.width > 0, image.size.height > 0 else { return }
    let s = image.size
    let k = max(bounds.width / s.width, bounds.height / s.height)
    let dest = Box(
      x: bounds.midX - s.width * k / 2, y: bounds.midY - s.height * k / 2, width: s.width * k,
      height: s.height * k)
    image.draw(
      in: dest, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true,
      hints: [.interpolation: NSImageInterpolation.high.rawValue])
  }
}
