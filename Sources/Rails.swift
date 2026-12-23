import AppKit

extension Mountain {
  /// Allocate the sky, the annual plan and authored cards before optional native panels.
  func applyRails() {
    guard !ready || desktop.onTarget else { return }
    let guide = Guides.current
    let screens = Place.screens
    compacted.removeAll()
    capacityIssues = 0
    if prefs.bool(forKey: "centerSky"), spot(.summit).pinned {
      saved.spots[Item.summit.rawValue]?.x = guide.screen.width / 2 - Ridge.target.width / 2
    }
    var occupied = others
    var done = Set<Item>()
    func place(_ item: Item, at frame: Box) {
      guard let tile = tiles[item] else { return }
      done.insert(item)
      occupied.append(frame)
      if tile.frameOnDesk != frame || !tile.isVisible { tile.setBox(frame) }
      if !tile.isVisible { tile.orderFrontRegardless() }
    }
    for item in Item.allCases {
      let s = spot(item)
      tiles[item]?.locked = s.pinned
      if s.hidden {
        tiles[item]?.orderOut(nil)
        done.insert(item)
      } else if (s.pinned || prefs.bool(forKey: "moved.\(item.rawValue)")) && item != .summit {
        let frame = s.rectangle(item)
        if screens.contains(where: { $0.contains(frame) }) && Place.fits(frame, occupied + shelf, 0.25) {
          place(item, at: frame)
        }
      }
    }
    if !done.contains(.summit) {
      let sky = spot(.summit).rectangle(.summit)
      if screens.contains(where: { $0.contains(sky) }) && Place.fits(sky, occupied + shelf, 0.25) {
        place(.summit, at: sky)
      } else {
        let b = Place.locate(sky, occupied + shelf, limits: screens)
        if Place.fits(b, occupied + shelf, 0.25) {
          place(.summit, at: b)
        } else {
          tiles[.summit]?.orderOut(nil)
          compacted.insert(.summit)
        }
      }
    } else {
      summit.eraseText()
      if summit.demo { summit.clear() }
    }
    func dock(_ item: Item, ideal: Bool = false) {
      if done.contains(item) { return }
      let size = spot(item).rectangle(item).size
      let nominal = (start[item] ?? spot(item)).rectangle(item).origin
      let b = Box(origin: nominal, size: size)
      let preferred: CardSide
      let side = Looks.current.spec.widgets[item.styleKey]?.side ?? .auto
      if side != .auto {
        preferred = side
      } else if item == .wishes && !custom.isEmpty {
        preferred = custom.first?.spec.side == .left ? .right : .left
      } else if ideal {
        preferred = (item == .progress || item == .picture) ? .right : .left
      } else {
        preferred = .auto
      }
      if ideal && side == .auto && guide.safe.contains(b) && Place.fits(b, occupied + shelf, 7.8) {
        place(item, at: b)
      } else if let available = guide.rail(size, side: preferred, occupied: occupied) {
        place(item, at: available)
      } else {
        tiles[item]?.orderOut(nil)
        compacted.insert(item)
      }
    }
    let template = plan.toolsToShow.count == 4 && custom.isEmpty
    dock(.wishes, ideal: template)
    if plan.action == .plan { dock(.hour, ideal: template) }
    for card in custom {
      if prefs.bool(forKey: "hideHTML") {
        card.panel.orderOut(nil)
        continue
      }
      let size = card.spec.size.points
      if let slot = guide.rail(size, side: card.spec.side ?? .auto, occupied: occupied) {
        occupied.append(slot)
        if card.panel.frame != Place.flip(slot) { card.panel.setFrame(Place.flip(slot), display: true) }
        if !card.panel.isVisible { card.panel.orderFrontRegardless() }
      } else {
        card.panel.orderOut(nil)
        capacityIssues += 1
      }
    }
    let order: [Item] =
      template ? [.progress, .months, .hour, .picture] : [.hour, .months, .progress, .picture]
    for type in order { dock(type, ideal: template) }
    if ready { report() }
  }
}
