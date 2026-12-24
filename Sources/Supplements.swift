import AppKit

extension Guides {
  /// Fill at most the three upper grid rows per side. Native frames are already in protected.
  /// Pair a half-width card with an existing half. Never invent a fourth row to squeeze one in.
  func supplementSlots(protected: [Box], native: [Box], cards: [Box]) -> [Box] {
    let axis = screen.width / 2
    let limit = min(safe.maxY, top + 3 * 180 - 8)
    let rows = (0..<3).map { top + CGFloat($0) * 180 }
    let short = CardSize.small.points
    let wide = CardSize.medium.points
    var taken = protected
    var visible = (cards + native).filter {
      $0.minY < limit && ($0.maxX <= left + 380 || $0.minX >= right - 36)
    }
    var answer = [Box]()
    for _ in 0..<4 {
      var winner: Box?
      var best = CGFloat.infinity
      for west in [true, false] {
        let x = west ? left : right
        let side = visible.filter { ($0.midX < axis) == west }
        let other = visible.filter { ($0.midX < axis) != west }
        func load(_ boxes: [Box]) -> CGFloat {
          boxes.reduce(0) { $0 + min(4, max(1, round($1.width * $1.height / 29584))) }
        }
        let own = load(side)
        let opposite = load(other)
        if own >= 6 { continue }
        var ys = rows
        for box in side {
          let shadow: CGFloat = native.contains(box) ? 8 : 0
          ys += [box.minY + shadow, box.maxY + 16 - shadow, box.minY - 180 + shadow]
        }
        for y in ys where y >= top - 10 && y + short.height <= limit + 3 {
          let band = Box(x: x, y: y, width: wide.width, height: wide.height)
          let full = Place.fits(band, taken, 7.8)
          let candidates =
            full
            ? [band] : [Box(origin: band.origin, size: short), Box(x: x + 180, y: y, width: 164, height: 164)]
          for box in candidates {
            guard safe.contains(box), Place.fits(box, taken, 7.8),
              west ? box.maxX <= axis - 12 : box.minX >= axis + 12
            else { continue }
            let pair =
              !full
              && side.contains { other in
                abs(box.midY - other.midY) <= 12 && abs(abs(box.midX - other.midX) - 180) <= 22
              }
            if !full && !pair { continue }
            let delta: CGFloat = full ? 2 : 1
            guard own + delta <= 6, own <= opposite || pair else { continue }
            let score = abs(own + delta - opposite) * 3 + ((y - top) / 180) + (pair ? -7 : 0)
            if score < best {
              best = score
              winner = box
            }
          }
        }
      }
      guard let box = winner else { break }
      answer.append(box)
      taken.append(box)
      visible.append(box)
    }
    return answer
  }
}
