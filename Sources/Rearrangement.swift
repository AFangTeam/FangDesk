import AppKit

/// A suggestion only. No foreign window identifier or accessibility action is retained.
struct ReflowProposal {
  let screen: CGSize
  let before: [Box]
  let after: [Box]
  let fixed: [Box]
  let categories: Int
  var changed: Bool { before != after }
  var moves: [[String: [CGFloat]]] {
    zip(before, after).map { ["from": $0.deskNumbers, "to": $1.deskNumbers] }
  }
  init(guide: Guides, map: DesktopMap, reserved: [Box], categories: Int = 4) {
    self.categories = categories
    screen = guide.screen
    before = map.native
    fixed = map.other + reserved
    var planned = [Box]()
    let row = guide.folderLine(avoiding: fixed, count: categories)
    let keep = fixed + row.indices.map { FolderSlot.box(row, $0) } + [Ridge.frame(guide.screen)]
    for (index, original) in map.native.enumerated() {
      let rest = Array(map.native.dropFirst(index + 1))
      let taken = keep + planned + rest
      let proposed = guide.rail(original.size, occupied: taken, folders: [])
      let west = original.midX < guide.screen.width / 2
      let already = planned.filter { ($0.midX < guide.screen.width / 2) == west }.count
      let balanced = already <= planned.count - already
      let onEdge = original.maxX <= guide.left + 360 || original.minX >= guide.right - 16
      if balanced && onEdge && Place.fits(original, keep + planned, 0) {
        planned.append(original)
      } else {
        planned.append(proposed ?? original)
      }
    }
    after = planned
  }
}

@MainActor final class ReflowView: NSView {
  let proposal: ReflowProposal
  override var isFlipped: Bool { true }
  init(_ proposal: ReflowProposal, frame: Box) {
    self.proposal = proposal
    super.init(frame: frame)
    setAccessibilityElement(true)
    setAccessibilityRole(.image)
    let details = zip(proposal.before, proposal.after).enumerated().compactMap { i, pair -> String? in
      guard pair.0 != pair.1 else { return nil }
      return L10n.text("第 %1$@ 块建议移到%2$@", String(describing: i+1), String(describing: pair.1.midX < proposal.screen.width/2 ? L10n.text("左侧") : L10n.text("右侧")))
    }
    setAccessibilityLabel(details.isEmpty ? L10n.text("保留现有位置") : details.joined(separator: "，"))
  }
  required init?(coder: NSCoder) { nil }
  override func draw(_ rect: Box) {
    let pairWidth = (bounds.width - 32) / 2
    for updated in [false, true] {
      let x: CGFloat = updated ? pairWidth + 32 : 0
      let width = proposal.screen.width
      let height = proposal.screen.height
      let k = min(pairWidth / width, (bounds.height - 24) / height)
      let frame = Box(
        x: x + (pairWidth - width * k) / 2, y: (bounds.height - 24 - height * k) / 2, width: width * k,
        height: height * k)
      fill(frame, color(updated ? 0x183543 : 0x334452), 9)
      NSGraphicsContext.saveGraphicsState()
      NSBezierPath(roundedRect: frame, xRadius: 9, yRadius: 9).addClip()
      func scaled(_ r: Box) -> Box {
        Box(x: frame.minX + r.minX * k, y: frame.minY + r.minY * k, width: r.width * k, height: r.height * k)
      }
      for r in proposal.fixed { fill(scaled(r), color(0xffffff, 0.14), 3) }
      if updated {
        label("10:24", frame.midX, frame.minY + frame.height * 0.235, 11, color(0xe1e9e8), .medium, 0.5, true)
        let radius = min(5, frame.height * 0.05)
        let dot = Box(
          x: frame.midX - radius, y: frame.minY + frame.height * 0.35, width: radius * 2, height: radius * 2)
        fill(dot, color(0xffcd83), radius)
        for j in 0..<proposal.categories {
          let cx = frame.midX + (CGFloat(j) - CGFloat(proposal.categories - 1) / 2) * frame.width * 0.085
          fill(
            Box(x: cx - 4.5, y: frame.minY + frame.height * 0.77, width: 9, height: 7), color(0xf0ba7b, 0.84),
            1.4)
        }
      }
      for (i, original) in (updated ? proposal.after : proposal.before).enumerated() {
        let frame = scaled(original).insetBy(dx: 0.9, dy: 0.9)
        let change = updated && proposal.before[i] != original
        fill(frame, change ? color(0xffcf92) : color(0xe5ebe9), min(4, frame.height * 0.20))
        if frame.height >= 9 && frame.width >= 10 {
          label(
            "\(i+1)", frame.midX, frame.midY, min(frame.height * 0.69, 12), color(0x1b343a), .semibold, 0.5,
            true)
        }
      }
      NSGraphicsContext.restoreGraphicsState()
      label(
        updated ? L10n.text("建议位置") : L10n.text("现在的位置"), x + pairWidth / 2, bounds.height - 10, 11.5, .secondaryLabelColor, .medium,
        0.5)
    }
    label("→", bounds.midX, (bounds.height - 24) / 2, 17, .secondaryLabelColor, .medium, 0.5)
  }
}
