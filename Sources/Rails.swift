import AppKit

extension Mountain {
  /// Reserve the fixed visual axis and all live obstacles first. Hints never authorize overlap.
  func applyRails() {
    guard !ready || desktop.onTarget else { return }
    let original = Guides.current
    let guide = original.clearingEdgeIcons(
      desktop.finder.other,
      centerWidth: plan.showSky ? Ridge.target.width : 0)
    compacted.removeAll()
    supplements.removeAll()
    capacityIssues = 0
    omittedHTML.removeAll()
    constrainClock()
    var occupied = others + shelf
    var done = Set<Item>()
    var planned = Set<String>()
    let hidden = Set(policy.omit ?? [])
    func place(_ item: Item, at frame: Box) {
      guard let tile = tiles[item] else { return }
      done.insert(item)
      occupied.append(frame)
      if tile.frameOnDesk != frame || !tile.isVisible { tile.setBox(frame) }
      if !tile.isVisible { tile.orderFrontRegardless() }
    }
    if !spot(.summit).hidden && original.safe.contains(Ridge.target) && Place.fits(Ridge.target, occupied, 4) {
      place(.summit, at: Ridge.target)
    } else {
      tiles[.summit]?.orderOut(nil)
      if spot(.summit).hidden {
        summit.eraseText()
        if summit.demo { summit.clear() }
      } else {
        compacted.insert(.summit)
      }
    }
    func hint(_ key: String) -> Pt? { policy.preferred(key, on: guide.screen) }
    if done.contains(.summit), let field = summit.scene?.field,
      original.safe.contains(field.box), Place.fits(field.box, occupied, 4) {
      skyLayer.place(field, summit: summit) { [weak self] in self?.cardMenu(.summit) ?? NSMenu() }
      occupied.append(field.box)
    } else { skyLayer.hide() }
    for item in Item.allCases where item != .summit {
      let s = spot(item)
      tiles[item]?.locked = s.pinned
      let requested = hint(item.styleKey) != nil && !prefs.bool(forKey: "exclude.\(item.styleKey)")
      if (s.hidden && !requested) || hidden.contains(item.styleKey) || (item == .picture && !picture.hasContent)
      {
        tiles[item]?.orderOut(nil)
        done.insert(item)
      } else if s.pinned || (hint(item.styleKey) == nil && prefs.bool(forKey: "moved.\(item.rawValue)")) {
        let frame = s.rectangle(item)
        if original.safe.contains(frame), Place.fits(frame, occupied, 7.8),
          frame.maxX <= guide.left + 345 || frame.minX >= guide.right - 1
        {
          place(item, at: frame)
        }
      }
    }
    let template =
      plan.toolsToShow == Set(["hour", "calendar", "photo", "year"]) && custom.isEmpty && hidden.isEmpty
      && others == desktop.finder.other
    func dock(_ item: Item) {
      if done.contains(item) { return }
      done.insert(item)
      let size = spot(item).rectangle(item).size
      var nominal = (start[item] ?? spot(item)).rectangle(item).origin
      if template { nominal.x = item == .progress || item == .picture ? guide.right : guide.left }
      let b = Box(origin: nominal, size: size)
      let wanted = hint(item.styleKey)
      let side = Looks.current.spec.widgets[item.styleKey]?.side ?? .auto
      let preferred: CardSide
      if side != .auto {
        preferred = side
      } else if item == .wishes && !custom.isEmpty && others.isEmpty {
        preferred = custom.first?.spec.side == .left ? .right : .left
      } else if template {
        preferred = (item == .progress || item == .picture) ? .right : .left
      } else {
        preferred = .auto
      }
      if template && wanted == nil && side == .auto && guide.safe.contains(b) && Place.fits(b, occupied, 7.8) {
        place(item, at: b)
      } else if let available = guide.rail(
        size, side: preferred, occupied: occupied, folders: [], preferred: wanted)
      {
        place(item, at: available)
      } else if item.sizes.contains(.small), size.width > 164,
        let small = guide.rail(
          CardSize.small.points, side: preferred, occupied: occupied, folders: [], preferred: wanted)
      {
        place(item, at: small)
      } else {
        tiles[item]?.orderOut(nil)
        compacted.insert(item)
      }
    }
    func dockCard(_ card: HTMLCard) {
      let name = card.spec.file
      guard planned.insert(name).inserted else { return }
      if prefs.bool(forKey: "hideHTML") || hidden.contains(name) {
        card.panel.orderOut(nil)
        return
      }
      if let slot = guide.rail(
        card.spec.size.points, side: card.spec.side ?? .auto, occupied: occupied,
        folders: [], preferred: hint(name))
      {
        occupied.append(slot)
        if card.panel.frame != Place.flip(slot) { card.panel.setFrame(Place.flip(slot), display: true) }
        if !card.panel.isVisible { card.panel.orderFrontRegardless() }
      } else {
        card.panel.orderOut(nil)
        omittedHTML.append(name)
        if name == plan.target { capacityIssues += 1 }
      }
    }
    // Protect linked actions and explicit coordinates before filling optional positions.
    if plan.action == .plan { dock(.hour) }
    for card in custom where card.spec.file == plan.target { dockCard(card) }
    for type in Item.allCases where type != .summit && hint(type.styleKey) != nil { dock(type) }
    for card in custom where hint(card.spec.file) != nil { dockCard(card) }
    dock(.wishes)
    for card in custom { dockCard(card) }
    for name in plan.tools ?? [] {
      if let item = Item.named(name), item.utility { dock(item) }
    }
    for item in Item.extras { dock(item) }
    let order: [Item] =
      template ? [.progress, .months, .hour, .picture] : [.hour, .months, .progress, .picture]
    for type in order { dock(type) }
    rebalanceSides(guide)
    balancePhotoHeight(guide)
    fillVacancies(guide)
    if ready { report() }
  }

  /// Complete existing rows first. Do not build another column, or waterfall into the Finder row.
  private func fillVacancies(_ g: Guides) {
    guard plan.stages.contains(.widgets), !plan.fillers.isEmpty else { return }
    let absent = Set(policy.omit ?? [])
    let files = Set(custom.map { String($0.spec.file.dropLast(5)).lowercased() })
    let before = panelFrames
    let slots = g.supplementSlots(
      protected: others + shelf + Array(before.values), native: deskMap.occupied,
      cards: Array(before.filter { $0.key != "sky" && $0.key != "artwork" }.values))
    var pool = plan.fillers.filter { item in
      guard !absent.contains(item.styleKey), !files.contains(item.styleKey),
        !prefs.bool(forKey: "exclude.\(item.styleKey)"),
        !compacted.contains(item), !spot(item).pinned, tiles[item]?.isVisible != true
      else { return false }
      if item == .picture { return picture.hasContent }
      return item.utility
    }
    for slot in slots {
      guard !pool.isEmpty else { break }
      let left = slot.midX < g.screen.width / 2
      let tiny = slot.width < 300
      let candidates = pool.filter { item in
        let style = Looks.current.spec.widgets[item.styleKey]
        if let side = style?.side, side != .auto && (side == .left) != left { return false }
        if let size = style?.size, size.points != slot.size { return false }
        return !tiny || item.sizes.contains(.small)
      }
      if let selected = candidates.first {
        guard let panel = tiles[selected] else { continue }
        pool.removeAll { $0 == selected }
        panel.setBox(slot)
        panel.orderFrontRegardless()
        supplements.insert(selected)
      }
    }
  }

  /// In a mixed column, use the existing photo's second supported height to align the bottoms.
  /// Never resize a viewer pin or fill the space reserved for Finder.
  private func balancePhotoHeight(_ guide: Guides) {
    guard !deskMap.occupied.isEmpty, let photo = tiles[.picture], photo.isVisible,
      !spot(.picture).pinned, !prefs.bool(forKey: "moved.\(Item.picture.rawValue)"),
      Looks.current.spec.widgets["photo"]?.size == nil, policy.positions?["photo"] == nil
    else { return }
    let box = photo.frameOnDesk
    guard box.size == CardSize.medium.points else { return }
    let left = box.midX < guide.screen.width / 2
    let sides = panelFrames.filter { $0.key != "sky" && $0.key != "artwork" && $0.key != "photo" }.map(\.value) + deskMap.occupied
    let opposite = sides.filter { r in
      left ? r.minX >= guide.right - 36 : r.maxX <= guide.left + 380
    }
    guard let bottom = opposite.map(\.maxY).max() else { return }
    let bigger = Box(origin: box.origin, size: CardSize.large.points)
    let protected = others + shelf + panelFrames.filter { $0.key != "photo" }.map(\.value)
    if abs(bigger.maxY - bottom) <= 24, guide.safe.contains(bigger), Place.fits(bigger, protected, 7.8) {
      photo.setBox(bigger)
    }
  }

  /// Preferences from different agents may put every tool on one edge. Count the native
  /// side windows too, preserve manual pins, and move only our own cards to safe vacancies.
  private func rebalanceSides(_ guide: Guides) {
    let mid = guide.screen.width / 2
    func isEdge(_ r: Box) -> Bool { r.maxX <= guide.left + 380 || r.minX >= guide.right - 36 }
    let names = Set(Item.allCases.filter { $0 != .summit }.map(\.styleKey) + custom.map { $0.spec.file })
    var cards = panelFrames.filter { names.contains($0.key) }
    let existing = deskMap.occupied.filter(isEdge)
    for _ in 0..<cards.count {
      let both = existing + Array(cards.values)
      let lCount = both.filter { $0.midX < mid }.count
      let rCount = both.count - lCount
      guard both.count >= 2 && (min(lCount, rCount) == 0 || abs(lCount - rCount) > 2) else { return }
      let left = lCount < rCount
      let keys = cards.keys.sorted { a, b in
        let pinnedA = policy.positions?[a] != nil
        let pinnedB = policy.positions?[b] != nil
        if pinnedA != pinnedB { return !pinnedA }
        let yA = cards[a]!.minY
        let yB = cards[b]!.minY
        return yA == yB ? a < b : yA > yB
      }
      var placed = false
      for key in keys {
        guard let box = cards[key], (box.midX < mid) != left else { continue }
        let item = Item.allCases.first { $0.styleKey == key }
        if let item, spot(item).pinned || prefs.bool(forKey: "moved.\(item.rawValue)") { continue }
        let occupied = others + shelf + panelFrames.filter { $0.key != key }.map(\.value)
        guard let slot = guide.rail(box.size, side: left ? .left : .right, occupied: occupied, folders: []),
          (slot.midX < mid) == left
        else { continue }
        if let item {
          tiles[item]?.setBox(slot)
        } else if let card = custom.first(where: { $0.spec.file == key }) {
          card.panel.setFrame(Place.flip(slot), display: true)
        } else {
          continue
        }
        cards[key] = slot
        placed = true
        break
      }
      if !placed { return }
    }
  }
}
