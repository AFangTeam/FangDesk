import AppKit

/// All routes, including restored and hand-edited profiles, use this decision.
/// The agent may choose the interaction independently of the visual vocabulary.
struct Composition {
  let frame: Box
  let motif: Motif
  let dark: Bool
  let analyzed: Bool
  let ridge: Bool
  let palette: [Int]
  let choices: [Motif]
  let recommended: Motif
  let adjusted: Bool
  let contour: [CGFloat]?
  let busy: Bool
  let strongContrast: Bool
  let markY: CGFloat
  let quietMark: Bool
  var field: SkyField?
  var leftInkIsLight: Bool?
  var clockFrame: Box { field == nil ? frame : SkyField.clock(frame) }
  var anchor: Pt {
    field?.anchor ?? Pt(x: frame.midX, y: frame.minY + frame.height * markY / 344)
  }

  var selectable: [Motif] { choices.filter { Motif.publicSet.contains($0) } }

  /// Preserve the axis. When the native windows leave only a small opening use a quiet, compact
  /// clock. If even that cannot fit, the host reports the conflict and leaves native windows alone.
  func fitting(_ g: Guides, avoiding obstacles: [Box]) -> Self {
    if g.safe.contains(clockFrame) && Place.fits(clockFrame, obstacles, 4) { return self }
    let w = g.screen.width
    let h = g.screen.height
    for d in [min(frame.width, 280), min(frame.width, 224), min(frame.width, 176)] {
      let start = g.safe.minY + 6
      let end = min(g.safe.maxY - d, h * 0.65 - d)
      guard end >= start else { continue }
      let ideal = min(end, max(start, frame.midY - d / 2))
      let ys = stride(from: start, through: end, by: 4).sorted { abs($0 - ideal) < abs($1 - ideal) }
      for y in ys {
        let b = Box(x: w / 2 - d / 2, y: y.rounded(), width: d, height: d)
        if g.safe.contains(b), Place.fits(b, obstacles, 7.8) {
          return Composition(
            frame: b, motif: .glint, dark: dark, analyzed: analyzed, ridge: false,
            palette: palette.isEmpty ? [0x33282a, 0x6d4d40] : palette, choices: [.glint], recommended: .glint,
            adjusted: true, contour: nil, busy: busy, strongContrast: true, markY: 168, quietMark: true)
        }
      }
    }
    return self
  }
  static func scale(_ size: CGSize) -> CGFloat {
    let k = min(size.width / 1536, size.height / 990, 1.60)
    // Keep the two sides equidistant even when the Dock is on one side.
    return max(1, round(k * 172)) / 172
  }

  static func build(
    size: CGSize, plan: DeskPlan, original: Bool, sample: SkySample?,
    obstacles: [Box] = [], safe: Box? = nil
  ) -> Composition {
    let w = size.width
    let h = size.height
    let bounds = safe ?? Box(x: 0, y: 38, width: w, height: h - 38)
    let wanted = plan.motif ?? .auto
    let oldOffset = plan.placement?.first.map { abs($0 - 0.50) > 0.0001 } ?? false
    let template = Ridge.frame(size)
    let mountainFits =
      original && bounds.contains(template) && template.maxY < h * 0.69 && Place.fits(template, obstacles, 0.5)
    if mountainFits {
      // The original mountain is calibrated to one specific ridge and sun.
      return Composition(
        frame: template, motif: .sun, dark: false, analyzed: false, ridge: true,
        palette: [], choices: [.sun], recommended: .sun,
        adjusted: oldOffset || (wanted != .auto && wanted != .sun),
        contour: nil, busy: false, strongContrast: false, markY: 236, quietMark: false)
    }
    let k = scale(size)
    let diameter = k * 344
    let top = max(bounds.minY + 6, min(56, h * 0.064))
    let bottom = max(top, min(bounds.maxY - diameter, h * 0.70 - diameter))
    let x = w / 2 - diameter / 2
    func box(_ mark: CGFloat) -> Box {
      Box(x: x, y: min(bottom, max(top, round(mark - 222 * k))), width: diameter, height: diameter)
    }
    func region(_ frame: Box, _ x1: CGFloat, _ y1: CGFloat, _ width: CGFloat, _ height: CGFloat) -> Box {
      Box(
        x: (frame.minX + x1 * k) / w, y: (frame.minY + y1 * k) / h, width: width * k / w, height: height * k / h
      )
    }
    let faces = (sample?.faces ?? []).map { $0.insetBy(dx: -0.018, dy: -0.020) }
    // Ignore image-wide saliency boxes. They cannot distinguish the subject from the sky.
    let subject = sample?.subject.flatMap { $0.width * $0.height < 0.29 ? $0 : nil }
    let hints = sample?.sceneHints ?? []
    let water = !hints.isDisjoint(with: ["waterfall", "lake", "ocean", "beach", "river"])
    let night =
      !hints.isDisjoint(with: ["night_sky", "stars"])
      || (hints.contains("night") && !hints.isDisjoint(with: ["sky", "blue_sky"]))
    let city = !hints.isDisjoint(with: ["cityscape", "skyscraper"])
    let dramatic = !hints.isDisjoint(with: ["fire", "lava"])
    let clearSky = !hints.isDisjoint(with: ["sky", "blue_sky", "sunset_sunrise"])
    let hot = sample?.hasBrightSource == true
    let candidate = sample?.skyline
    let canTrace = !hot && !night && !dramatic && !city && !water && clearSky && hints.contains("mountain")
    let edge = canTrace ? candidate : nil
    let ideal = edge.map { $0.level - 14 * k } ?? h * (city || night ? 0.30 : water ? 0.35 : 0.362)
    var best = CGFloat.infinity
    var result = box(ideal)
    // Stay on the main display's axis. Only change elevation to protect the photo.
    let elevations: [CGFloat] = [
      ideal, h * 0.30, h * 0.328, h * 0.355, h * 0.39, h * 0.424, h * 0.45, h * 0.47, top + 222 * k,
    ]
    for elevation in elevations {
      let rect = box(elevation)
      let title = region(rect, 33, 6, 278, 133)
      let shape = region(rect, 112, 154, 120, 120)
      let a = sample?.measure(title)
      let b = sample?.measure(shape)
      let blocked = obstacles.contains { rect.intersects($0) }
      let face = faces.contains { $0.intersects(title) }
      let cover = faces.contains { $0.intersects(shape) }
      var cost = abs(rect.minY - box(ideal).minY) / h * 0.85
      cost += CGFloat(a?.texture ?? 0) * 1.6
      cost += CGFloat(b?.texture ?? 0) * (edge != nil ? 0.02 : 0.18)
      if face { cost += 45 }
      if cover { cost += 4 }
      if blocked { cost += 16 }
      if let subject, subject.intersects(title) { cost += 0.09 }
      if rect.minY + 222 * k < h * 0.296 { cost += 0.04 }
      if cost < best {
        result = rect
        best = cost
      }
    }
    let title = region(result, 33, 6, 278, 133)
    let shape = region(result, 114, 159, 116, 116)
    let small = region(result, 122, 151, 100, 57)
    let ink = sample?.measure(title)
    let field = sample?.measure(shape)
    let detail = sample?.measure(small)
    let dark = (ink?.brightness ?? (original ? 0.82 : 0.23)) < 0.506
    let busy = (ink?.texture ?? 0) > 0.088
    // Strong detail or opposing tones across the same line can erase half the digits.
    let strongContrast = (ink?.texture ?? 0) > 0.325
    var split: Bool?
    if strongContrast, let sample {
      let left = sample.measure(region(result, 40, 13, 122, 108))
      let right = sample.measure(region(result, 182, 13, 122, 108))
      if abs(left.brightness - right.brightness) > 0.53 && max(left.texture, right.texture) < 0.15 {
        split = left.brightness < right.brightness
      }
    }
    let protected =
      !faces.isEmpty
      || subject.map {
        $0.width * $0.height < 0.21 && $0.intersects(shape)
      } == true
    let clean = (field?.texture ?? 1) < 0.095
    let light = field?.brightness ?? 0.4
    let tooBusy = (detail?.texture ?? 1) > 0.14
    let traced = edge != nil && abs(result.minY + 222 * k - ideal) < 2 * k && !busy && !protected
    var pool: [Motif] = [.glint]
    if let sample, !protected && !dramatic && !strongContrast {
      if traced {
        pool = [.sun, .arc, .glint]
      } else if !city && !water && night && light < 0.46 && clean && !hot {
        pool = hints.contains("stars") ? [.constellation, .moon, .glint] : [.moon, .constellation, .glint]
      } else if water && !tooBusy && !busy {
        pool = [.ripple, .glint]
      } else if !city && clearSky && !hot && clean && !busy && light > 0.54
        && !hints.isDisjoint(with: ["blue_sky", "sunset_sunrise", "mountain"]) && (field?.texture ?? 1) < 0.045
        && subject?.intersects(shape) != true
      {
        // An isolated disk is permitted only over unquestionably empty sky.
        pool = hints.contains("sunset_sunrise") ? [.sun, .arc, .glint] : [.arc, .glint, .sun]
      } else if !tooBusy && !busy && !hot && (detail?.texture ?? 1) < 0.075 {
        pool = city || sample.sceneHints.isEmpty ? [.glint, .arc] : [.arc, .glint]
      }
    }
    // The agent can name a favorite, never force it across a face, existing light source or busy crop.
    if sample != nil && !protected && !dramatic && !strongContrast && !hot && !city && !busy && clean && !tooBusy
    {
      let extra: Motif?
      if night && !water && light < 0.46 && !hints.contains("moon") {
        extra = .planet
      } else if water && !night && !hints.contains("waterfall") {
        extra = .sail
      } else if hints.contains("forest") && !night {
        extra = .sprig
      } else if clearSky && !night && !water && light > 0.54 {
        extra = .flight
      } else {
        extra = nil
      }
      if let extra {
        let prefers =
          (extra == .sprig && plan.action == .habit)
          || (extra == .sail && plan.action == .reflection)
          || ((extra == .flight || extra == .planet) && plan.action == .rest)
        if prefers { pool.insert(extra, at: 0) } else { pool.append(extra) }
      }
    }
    // A mark can independently look for a surface away from the clock. Keep the
    // calibrated ridge, protected photos and older profiles on their original axes.
    var fields = [Motif: SkyField]()
    if let sample, plan.version == 2, !traced, !dramatic, faces.isEmpty, !strongContrast {
      var cache = [SkyField.Zone: SkyField]()
      var tried = Set<SkyField.Zone>()
      func find(_ zone: SkyField.Zone) -> SkyField? {
        if tried.insert(zone).inserted {
          cache[zone] = SkyField.find(
            zone, in: sample, size: size, clock: result, safe: bounds,
            avoiding: obstacles, lines: nil)
        }
        return cache[zone]
      }
      func offer(_ mark: Motif, in zone: SkyField.Zone, prefer: Bool = false) {
        guard var field = find(zone) else { return }
        if mark == .trace || mark == .ink { field.lines = plan.skyLines }
        fields[mark] = field
        if prefer { pool.removeAll { $0 == mark }; pool.insert(mark, at: 0) }
        else if !pool.contains(mark) { pool.append(mark) }
      }
      let falls = hints.contains("waterfall")
      let forest = !hints.isDisjoint(with: ["forest","woodland","tree","foliage"])
      let bloom = !hints.isDisjoint(with: ["flower","blossom","cherry_blossom"])
      for mark in pool {
        switch mark {
        case .ripple, .sail: offer(mark, in: .water)
        case .moon, .planet, .flight, .constellation, .sun: offer(mark, in: .air)
        case .sprig: offer(mark, in: .grove)
        default: offer(mark, in: .accent)
        }
      }
      if !hot && !city {
        if falls {
          // Mist is the surface. A floating sail or drop up in the sky is misleading.
          pool.removeAll { $0 == .ripple || $0 == .sail }
          offer(.mistbow, in: .mist, prefer: true)
        } else if water && !night {
          offer(.tide, in: .water, prefer: plan.action != .reflection && plan.action != .water)
          offer(.ripple, in: .water, prefer: plan.action == .water)
        }
        if !water && !night && sample.reflectsSky { offer(.tide, in: .water, prefer: true) }
        if night && light < 0.46 {
          offer(.meteor, in: .air, prefer: plan.action == .unfold)
          offer(.aurora, in: .curtain, prefer: plan.action == .focus)
        }
        if forest && !water && !night {
          offer(.fireflies, in: .grove, prefer: plan.action != .habit && find(.grove)?.lightInk == true)
          if light > 0.39 { offer(.petals, in: .grove) }
        }
        if bloom { offer(.petals, in: .grove, prefer: true) }
        if !night && !water && !forest && !sample.reflectsSky && clearSky && !protected && !busy && light > 0.52 {
          offer(.flight, in: .air, prefer: pool[0] == .arc && plan.action != nil && plan.action != .plan)
        }
      }
      if !hot && !busy && !protected {
        offer(.trace, in: .accent, prefer: plan.skyLines != nil && wanted == .auto)
        if plan.skyLines != nil { offer(.ink, in: .accent) }
      }
      pool.removeAll { mark in
        fields[mark] == nil && [.tide, .ripple, .sail, .mistbow, .petals, .fireflies, .aurora, .meteor, .trace, .ink].contains(mark)
      }
    }
    if !pool.contains(.glint) { pool.append(.glint) }
    let recommended = pool[0]
    let picked = pool.contains(wanted) ? wanted : recommended
    let localEdge = picked == .sun && traced ? edge?.heights.map { ($0 - result.minY) / k } : nil
    let markY: CGFloat
    switch picked {
    case .glint: markY = 168
    case .arc, .ripple, .flight, .sail, .sprig: markY = 195
    default: markY = 222
    }
    let subtle = faces.contains { $0.intersects(small) }
    let cool = (ink?.b ?? 0) > (ink?.r ?? 0) + 0.02
    let palette =
      dark
      ? (cool ? [0xf3f5f5, 0xc5dbe5] : [0xfff8eb, 0xefd1ac])
      : (cool ? [0x182d39, 0x365564] : [0x33282a, 0x6d4d40])
    return Composition(
      frame: result, motif: picked, dark: dark, analyzed: sample != nil, ridge: false,
      palette: palette, choices: pool, recommended: recommended,
      adjusted: oldOffset || wanted != .auto && picked != wanted, contour: localEdge,
      busy: busy, strongContrast: strongContrast, markY: markY, quietMark: subtle, field: fields[picked], leftInkIsLight: split)
  }
}
