import AppKit

/// A small, transparent patch of the *wallpaper*, independent of the clock.
/// Screen points use the upper-left origin. No photo, caption or code enters the recipe.
struct SkyField {
  static let canvas = CGSize(width: 440, height: 192)
  let box: Box
  let lightInk: Bool
  let hue: Int
  var lines: [[[Double]]]?
  var horizon: [CGFloat]?
  // Keep the button on a visible star even for off-center, hand-drawn paths.
  static func star(_ point: [Double]) -> Pt {
    Pt(x: (point[0] - 50) * 3.26, y: (point[1] - 50) * 1.02)
  }
  var focalPoint: Pt {
    guard let lines else { return .zero }
    return lines.joined().map(Self.star).min { hypot($0.x,$0.y) < hypot($1.x,$1.y) } ?? .zero
  }
  var anchor: Pt {
    let p = focalPoint
    return Pt(x: box.midX + p.x * box.width / Self.canvas.width,
              y: box.midY + p.y * box.height / Self.canvas.height)
  }
  var hit: Box {
    let d = min(106, max(46, (box.width / Self.canvas.width * 91).rounded()))
    return Box(x: (anchor.x - d / 2).rounded(), y: (anchor.y - d * 0.38).rounded(), width: d, height: (d * 0.76).rounded())
  }
  static func valid(_ lines: [[[Double]]]) -> Bool {
    (1...6).contains(lines.count) && lines.allSatisfy { line in
      (2...24).contains(line.count) && line.allSatisfy {
        $0.count == 2 && $0.allSatisfy { $0.isFinite && (0...100).contains($0) }
      } && line.contains { hypot($0[0] - line[0][0], $0[1] - line[0][1]) >= 4 }
    } && lines.reduce(0) { $0 + $1.count } <= 64
  }
  static func clock(_ frame: Box) -> Box {
    Box(origin: frame.origin, size: CGSize(width: frame.width, height: ceil(frame.width * 168 / 344)))
  }

  // Evaluate a few plausible positions on the actual crop. A lake and a patch of sky
  // on the same image have different domains. Keep the side columns and lower row free.
  enum Zone { case air, mist, water, grove, accent, curtain }
  static func find(
    _ zone: Zone, in sample: SkySample, size: CGSize, clock: Box, safe: Box,
    avoiding obstacles: [Box], lines: [[[Double]]]?
  ) -> SkyField? {
    let w = size.width, h = size.height
    let margin = w >= 1080 ? CGFloat(366) : w * 0.24
    let left = max(margin, safe.minX + 6)
    let right = min(w - margin, safe.maxX - 6)
    let factor = min(1.58, w / 1540, h / 970, (right - left - 10) / canvas.width)
    guard factor >= 0.46 else { return nil }
    let preferred: CGFloat
    let elevation: [CGFloat]
    switch zone {
    case .air, .curtain:
      preferred = sample.sceneHints.contains("cityscape") ? 0.29 : 0.322
      elevation = [0.29,0.32,0.35,0.38,0.41,0.44,0.47,0.50]
    case .water:
      preferred = 0.576
      elevation = [0.50,0.535,0.56,0.584,0.605,0.628,0.65]
    case .mist:
      preferred = 0.523
      elevation = [0.46,0.49,0.512,0.54,0.57,0.60]
    case .grove:
      preferred = 0.46
      elevation = [0.36,0.405,0.44,0.48,0.52,0.56,0.60]
    case .accent:
      preferred = 0.385
      elevation = [0.31,0.34,0.375,0.40,0.425,0.455,0.49,0.525,0.56]
    }
    let avoid = obstacles + [Self.clock(clock)]
    let faces = sample.faces.map { $0.insetBy(dx: -0.018, dy: -0.025) }
    let subject = sample.subject.flatMap { $0.width * $0.height < 0.28 ? $0 : nil }
    let inset: CGFloat = zone == .mist || zone == .water ? 0 : 0.085
    var best = CGFloat.infinity
    var winner: SkyField?
    for ratio: CGFloat in [1, 0.79, 0.61] {
      let width = zone == .curtain ? min(right - left - 16, w * 0.56, h * 1.12) :
        min(right - left - 10, canvas.width * factor * (zone == .grove ? 1.39 : 1))
      let dw = floor(width * ratio)
      let dh = (canvas.height * factor * (zone == .grove ? 1.21 : 1) * ratio).rounded()
      guard dw >= 192 else { continue }
      for level in elevation {
        for offset: CGFloat in [inset,-inset,0,-0.055,0.055,-0.13,0.13,-0.174,0.174] {
          let x = max(left, min(right - dw, (w * (0.5 + offset) - dw * 0.5).rounded()))
          let y = (h * level - dh * 0.5).rounded()
          let area = Box(x: x, y: y, width: dw, height: dh)
          guard safe.contains(area), area.maxY <= 0.715 * h, Place.fits(area, avoid, 7.8) else { continue }
          let normal = Box(x: x / w, y: y / h, width: dw / w, height: dh / h)
          let center = normal.insetBy(dx: normal.width * 0.265, dy: normal.height * 0.275)
          guard !faces.contains(where: { $0.intersects(normal) }) else { continue }
          if zone != .mist && zone != .water && subject?.contains(Pt(x: center.midX, y: center.midY)) == true { continue }
          let main = sample.measure(center)
          let texture = CGFloat(main.texture)
          let field = sample.measure(normal)
          var score = abs(level - preferred) * 1.72 + (1 - ratio) * 0.47
          score += abs(abs(normal.midX - 0.5) - inset) * 0.88
          score += texture * 0.98 + CGFloat(field.texture) * 0.32
          if zone != .mist && subject?.intersects(center) == true { score += 0.27 }
          switch zone {
          case .water:
            // Prefer a quiet reflective strip below the shore. Penalize ridges or foliage.
            score += max(0, CGFloat(main.g - main.b) * 1.7)
            if texture > 0.235 { continue }
          case .mist:
            // Find the brighter tongue of spray instead of projecting ripples onto the sky.
            score -= CGFloat(main.brightness) * 0.33
            score += abs(normal.midX - 0.5) * 1.5
          case .curtain:
            if main.brightness > 0.53 || texture > 0.26 { continue }
            score += abs(normal.midX - 0.5) * 1.8 + (1 - ratio) * 1.55
          case .air:
            if texture > 0.138 || field.texture > 0.21 { continue }
          case .grove:
            score += CGFloat(main.brightness) * 0.14
            if texture > 0.28 { continue }
          case .accent:
            if texture > 0.19 { continue }
          }
          guard score < best else { continue }
          best = score
          let light = main.brightness < 0.49
          let cool = main.b > main.r + 0.025
          let tone = light ? (cool ? 0xffebbf : 0xfff3cf) : (cool ? 0x183948 : 0x502f39)
          winner = SkyField(box: area, lightInk: light, hue: tone, lines: lines)
        }
      }
    }
    if zone == .curtain, let frame = winner?.box {
      // Sample a small vertical profile across the actual wallpaper crop. Detect a
      // darker foreground and taper the curtain before the mountain or tree edge.
      var edge = [CGFloat]()
      for i in 0...112 {
        let x = (frame.minX + CGFloat(i) * frame.width / 112) / w
        var peak = 0.0
        var stop = 96.0
        for j in 0...52 {
          let y = 0.08 + (frame.maxY / h - 0.08) * CGFloat(j) / 52
          let band = sample.measure(Box(x: x - 0.006, y: y, width: 0.012, height: 0.01))
          let b = band.brightness
          if (b < peak * 0.78 && peak - b > 0.048) || (band.g - band.b > 0.05 && b < 0.28) {
            stop = max(-96, min(96, (y * h - frame.midY) * canvas.height / frame.height - 4))
            break
          }
          peak = max(peak,b)
        }
        edge.append(stop)
      }
      // A window of sky must remain at the interactive point.
      if edge[54...58].max() ?? -96 < -25 { return nil }
      winner?.horizon = edge
    }
    return winner
  }
}
