import AppKit

/// AFang's original layered landscape, rendered locally with System Symbols at each scale.
@MainActor enum FolderArt {
  static let symbols = [
    "movieclapper.fill", "shippingbox.fill", "paperplane.fill", "book.closed.fill", "archivebox.fill",
  ]
  static func make(_ i: Int, folder: FolderSpec, theme: DeskTheme) -> NSImage {
    let colors = theme.icons
    func c(_ v: Int, _ a: CGFloat = 1) -> NSColor {
      NSColor(
        srgbRed: CGFloat(v >> 16) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255,
        alpha: a)
    }
    func grad(_ p: NSBezierPath, _ cs: [NSColor], angle: CGFloat = 90) {
      NSGradient(colors: cs)!.draw(in: p, angle: angle)
    }
    func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ radius: Double) -> NSBezierPath {
      NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: radius, yRadius: radius)
    }
    func scope(_ a: () -> Void) {
      NSGraphicsContext.saveGraphicsState()
      a()
      NSGraphicsContext.restoreGraphicsState()
    }
    func shade(_ y: Double, _ blur: Double, _ col: NSColor, _ a: () -> Void) {
      scope {
        let s = NSShadow()
        s.shadowOffset = NSSize(width: 0, height: -y)
        s.shadowBlurRadius = blur
        s.shadowColor = col
        s.set()
        a()
      }
    }
    func paint(_ i: Int, _ s: Int) -> NSBitmapImageRep {
      let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: s, pixelsHigh: s, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
      scope {
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let cg = NSGraphicsContext.current!.cgContext
        let f = CGFloat(s) / 1024
        cg.translateBy(x: 0, y: CGFloat(s))
        cg.scaleBy(x: 1, y: -1)
        cg.scaleBy(x: f, y: f)
        let pal = colors[i % colors.count]
        let back = NSBezierPath()
        back.move(to: .init(x: 50, y: 272))
        back.curve(
          to: .init(x: 162, y: 160), controlPoint1: .init(x: 50, y: 199), controlPoint2: .init(x: 89, y: 160))
        back.line(to: .init(x: 349, y: 160))
        back.curve(
          to: .init(x: 440, y: 198), controlPoint1: .init(x: 394, y: 160), controlPoint2: .init(x: 408, y: 168))
        back.curve(
          to: .init(x: 530, y: 235), controlPoint1: .init(x: 471, y: 226), controlPoint2: .init(x: 488, y: 235))
        back.line(to: .init(x: 864, y: 235))
        back.curve(
          to: .init(x: 974, y: 345), controlPoint1: .init(x: 934, y: 235), controlPoint2: .init(x: 974, y: 275))
        back.line(to: .init(x: 974, y: 735))
        back.curve(
          to: .init(x: 854, y: 855), controlPoint1: .init(x: 974, y: 817), controlPoint2: .init(x: 936, y: 855))
        back.line(to: .init(x: 170, y: 855))
        back.curve(
          to: .init(x: 50, y: 735), controlPoint1: .init(x: 88, y: 855), controlPoint2: .init(x: 50, y: 817))
        back.close()
        shade(12 * f, 17 * f, c(0x241820, 0.32)) {
          c(pal[3]).setFill()
          back.fill()
        }
        grad(back, [c(pal[1]), c(pal[3]), c(pal[2])])
        scope {
          back.addClip()
          c(0xFFFFFF, 0.4).setStroke()
          back.lineWidth = 12
          back.stroke()
        }
        for j in 0...1 {
          let r = rect(94 - Double(j) * 13, 265 + Double(j) * 31, 836 + Double(j) * 26, 448, 48)
          shade(0, 14 * f, c(pal[3], 0.56)) {
            c(0xfff9eb).setFill()
            r.fill()
          }
          grad(r, [c(0xfffffa), c(pal[0]), c(pal[2])])
        }
        let front = rect(45, 333, 934, 531, 105)
        shade(-6 * f, 16 * f, c(pal[3], 0.32)) {
          c(pal[2]).setFill()
          front.fill()
        }
        scope {
          front.addClip()
          grad(front, [c(pal[0]), c(pal[1]), c(pal[2])], angle: 81)
          let tint = NSBezierPath(ovalIn: NSRect(x: 9, y: 367, width: 960, height: 930))
          NSGradient(starting: c(0xffffff, 0.22), ending: c(0xffffff, 0))!.draw(
            in: tint, relativeCenterPosition: .init(x: -0.9, y: -0.8))
          for j in 0...2 {
            let p = NSBezierPath()
            let paths: [[(Double, Double)]] = [
              [
                (-25, 617), (141, 577), (237, 627), (398, 663), (556, 688), (677, 625), (791, 614), (922, 529),
                (1034, 552),
              ],
              [
                (-25, 641), (103, 603), (224, 649), (387, 719), (515, 705), (681, 661), (764, 695), (883, 641),
                (1034, 629),
              ],
              [
                (-25, 716), (125, 687), (282, 725), (411, 790), (615, 738), (773, 761), (950, 713), (1034, 703),
              ],
            ]
            for (k, point) in paths[j].enumerated() {
              let pt = CGPoint(x: i % 2 == 1 ? 1024 - point.0 : point.0, y: point.1)
              if k == 0 { p.move(to: pt) } else { p.line(to: pt) }
            }
            p.line(to: .init(x: i % 2 == 1 ? -52 : 1084, y: 956))
            p.line(to: .init(x: i % 2 == 1 ? 1084 : -52, y: 956))
            p.close()
            grad(p, [c(pal[j > 0 ? 3 : 2], j == 0 ? 0.42 : 0.29), c(pal[3], 0.1)])
          }
          c(0xFFFFFF, 0.44).setStroke()
          front.lineWidth = 10
          front.stroke()
          let lip = rect(50, 341, 924, 517, 100)
          c(pal[3], 0.14).setStroke()
          lip.lineWidth = 3
          lip.stroke()
        }
        cg.saveGState()
        cg.translateBy(x: 0, y: 1024)
        cg.scaleBy(x: 1, y: -1)
        let image =
          (NSImage(
            systemSymbolName: theme == .original && folder.groups == nil
              ? symbols[i] : (folder.symbol ?? symbols[i]),
            accessibilityDescription: nil) ?? NSImage(
            systemSymbolName: "folder.fill", accessibilityDescription: nil)!).withSymbolConfiguration(
            .init(pointSize: 275, weight: .semibold))!.withSymbolConfiguration(
            .init(paletteColors: [c(0xFFFEF7)]))!
        let size = image.size
        let h: CGFloat = min([271, 275, 257, 265, 268][i], 588 * size.height / max(size.width, 1))
        let w = h * size.width / size.height
        let target = NSRect(x: 512 - w / 2 - (i == 2 ? 8 : 0), y: 1024 - 584 - h / 2, width: w, height: h)
        shade(9 * f, 10 * f, c(pal[3], 0.60)) {
          image.draw(in: target, from: .zero, operation: .sourceOver, fraction: 1)
        }
        cg.restoreGState()
      }
      return rep
    }
    let icon = NSImage(size: NSSize(width: 512, height: 512))
    for s in [1024, 512, 256, 128, 64, 32] {
      let rep = paint(i, s)
      rep.size = icon.size
      icon.addRepresentation(rep)
    }
    return icon
  }
}
