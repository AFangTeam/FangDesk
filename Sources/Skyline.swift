import AppKit
import ImageIO

/// The real edge of a daylight mountain. Only the small center band is examined,
/// once at setup or display change. No pixels or masks are written to disk.
struct Skyline {
  let heights: [CGFloat]  // screen y, one entry per half point on the 344 point canvas
  let level: CGFloat

  static func detect(_ image: CGImage, screen: CGSize, scale: CGFloat) -> Self? {
    let w = 688
    let h = 720
    let top = 0.21 * screen.height
    let band = 0.365 * screen.height
    let canvasWidth = 344 * scale
    let cover = max(screen.width / CGFloat(image.width), screen.height / CGFloat(image.height))
    let drawWidth = CGFloat(image.width) * cover
    let drawHeight = CGFloat(image.height) * cover
    let x0 = (screen.width - canvasWidth) / 2
    let x = (screen.width - drawWidth) / 2 - x0
    let y = (screen.height - drawHeight) / 2 - top
    let box = Box(
      x: x * CGFloat(w) / canvasWidth, y: (band - y - drawHeight) * CGFloat(h) / band,
      width: drawWidth * CGFloat(w) / canvasWidth, height: drawHeight * CGFloat(h) / band)
    var pixels = [UInt8](repeating: 0, count: w * h * 4)
    let ok = pixels.withUnsafeMutableBytes { data -> Bool in
      guard
        let ctx = CGContext(
          data: data.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
          space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
      else { return false }
      ctx.interpolationQuality = .high
      ctx.draw(image, in: box)
      return true
    }
    guard ok else { return nil }
    // Demand a sustained color step, with a clean lead-in and higher-frequency
    // detail below. A gradient, sky noise or isolated light is not a horizon.
    func distance(_ i: Int, _ j: Int) -> Int {
      let a = abs(Int(pixels[i]) - Int(pixels[j]))
      let b = abs(Int(pixels[i + 1]) - Int(pixels[j + 1]))
      let c = abs(Int(pixels[i + 2]) - Int(pixels[j + 2]))
      return max(a, b, c) + (a + b + c) / 3
    }
    let stride = w * 4
    var steps = [Int](repeating: -1, count: w)
    for col in 0..<w {
      let base = col * 4
      var row = 12
      while row < h - 30 {
        let i = row * stride + base
        if distance(i - 5 * stride, i + 5 * stride) > 64 && distance(i - 10 * stride, i + 12 * stride) > 72
          && distance(i - 10 * stride, i + 25 * stride) > 52 && distance(i - 11 * stride, i - 6 * stride) < 34
        {
          var cut = row
          var peak = 0
          for at in row - 5...row + 6 {
            let j = at * stride + base
            let delta = distance(j - stride, j + stride)
            if delta > peak {
              cut = at
              peak = delta
            }
          }
          if peak >= 21 {
            steps[col] = cut
            break
          }
        }
        row += 2
      }
    }
    let core = steps[(w / 2 - 120)..<(w / 2 + 120)]
    let found = core.filter { $0 >= 0 }
    guard found.count >= 211 else { return nil }
    let jumps = zip(core, core.dropFirst()).filter { abs($0 - $1) > 24 }.count
    guard jumps < 17 else { return nil }
    let valid = steps[(w / 2 - 82)..<(w / 2 + 82)].filter { $0 >= 0 }.sorted()
    guard valid.count > 124 else { return nil }
    let baseline = valid[valid.count * 2 / 5]
    func mapped(_ row: Int) -> CGFloat { top + (CGFloat(row) + 0.5) / CGFloat(h) * band }
    let level = mapped(baseline)
    guard (0.32...0.515).contains(level / screen.height) else { return nil }
    var fixed = steps
    var last = -1
    for col in 0..<w where steps[col] >= 0 {
      if last < 0 {
        for b in 0..<col { fixed[b] = steps[col] }
      } else if last + 1 < col {
        for b in (last + 1)..<col {
          fixed[b] = steps[last] + (steps[col] - steps[last]) * (b - last) / (col - last)
        }
      }
      last = col
    }
    if last + 1 < w { for b in (last + 1)..<w { fixed[b] = fixed[last] } }
    let contour = fixed.indices.map { i -> CGFloat in
      let p = fixed[max(i - 1, 0)]
      let q = fixed[i]
      let r = fixed[min(w - 1, i + 1)]
      let mid = p + q + r - min(p, q, r) - max(p, q, r)
      return mapped(mid)
    }
    return Skyline(heights: contour, level: level)
  }
}
