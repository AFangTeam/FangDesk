import AppKit
import Carbon

/// Pure geometry. Finder owns every icon, its label, drag-and-drop and the context menu.
enum FolderSlot {
  static func box(_ anchors: [Pt], _ i: Int) -> Box {
    let w = min(130, max(82, anchors[1].x - anchors[0].x - 12))
    return Box(x: anchors[i].x - w / 2, y: anchors[i].y - w / 2, width: w, height: w + 18)
  }

  static func occupied(_ point: Pt, side: CGFloat = 102) -> Box {
    Box(x: point.x - side / 2, y: point.y - side / 2, width: side, height: side + 24)
  }
}

/// Public Finder view options only. We never write these settings.
struct FinderMetrics: Equatable {
  var icon: CGFloat = 96
  var rightLabel = false
  var automatic = false
  func box(_ p: Pt) -> Box {
    let side = min(128, max(16, icon))
    if rightLabel {
      return Box(
        x: p.x - side / 2, y: p.y - max(side, 42) / 2,
        width: side + 124, height: max(side, 42))
    }
    let w = max(88, side)
    return Box(x: p.x - w / 2, y: p.y - side / 2, width: w, height: side + 28)
  }
  var minimumStep: CGFloat { box(.zero).width + 8 }
  var labelShift: CGFloat { rightLabel ? 62 : 0 }
}

struct FinderFrames: Equatable {
  var other: [Box] = []
  var own: [Box] = []
  var measured = false
  var metrics = FinderMetrics()
  var positions = [String: DesktopPoint]()

  func accepts(_ names: [String], at target: [Pt], tolerance: Double = 12) -> Bool {
    guard measured, (3...5).contains(names.count), target.count == names.count else { return false }
    return names.enumerated().allSatisfy { index, name in
      guard let p = positions[name]?.point else { return false }
      return abs(p.x - target[index].x) <= tolerance && abs(p.y - target[index].y) <= tolerance
    }
  }
}

/// Finder's scripting dictionary exposes desktop position. All strings travel as event parameters.
/// We never change icon size, stacks, sort order or the positions of unrelated desktop objects.
@MainActor enum FinderDesktop {
  static let source = """
    on readpoints(wanted, changes, folderMode)
      with timeout of 10 seconds
        tell application id "com.apple.finder"
          set coords to {}
          if (count of changes) > 0 then
            repeat with i from 1 to count of wanted
              set itemName to item i of wanted
              set xy to item i of changes
              try
                if folderMode then
                  set desktop position of folder itemName of desktop to xy
                else
                  set desktop position of file itemName of desktop to xy
                end if
              end try
            end repeat
            delay 0.4
          end if
          repeat with itemName in wanted
            try
              if folderMode then
                set xy to desktop position of folder (contents of itemName) of desktop
              else
                set xy to desktop position of file (contents of itemName) of desktop
              end if
              set end of coords to {(item 1 of xy) as integer, (item 2 of xy) as integer}
            on error
              set end of coords to {}
            end try
          end repeat
          set scene to {}
          try
            set pointsOnDesk to desktop position of every item of desktop
            repeat with pt in pointsOnDesk
              try
                set end of scene to {(item 1 of pt) as integer, (item 2 of pt) as integer}
              end try
            end repeat
          on error
            return {}
          end try
          set sizing to {}
          try
            set opts to icon view options of window of desktop
            set autoSort to ((arrangement of opts) is not «constant earrnarr» and (arrangement of opts) is not (snap to grid))
            set sizing to {(icon size of opts) as integer, ((label position of opts) = right), autoSort}
          end try
          return {coords, scene, sizing}
        end tell
      end timeout
    end readpoints
    """

  // A typed file lookup in Finder does not return a directory. Record both before the first write.
  static func snapshot(_ items: [MoveItem]) -> [String: DesktopPoint]? {
    if items.isEmpty { return query([]).measured ? [:] : nil }
    var all = [String: DesktopPoint]()
    for folder in [true, false] {
      var names = items.filter { $0.isFolder == folder }.map(\.name)
      while !names.isEmpty {
        let batch = Array(names.prefix(200))
        names.removeFirst(batch.count)
        let map = settled(batch, folders: folder)
        guard map.measured, map.positions.count == batch.count else { return nil }
        for (name, pt) in map.positions { all[name] = pt }
      }
    }
    return all
  }

  /// Finder updates its index asynchronously after renames. Wait briefly for newly created names.
  static func settled(_ names: [String], folders: Bool = true) -> FinderFrames {
    var map = query(names, folders: folders)
    for _ in 0..<6 where map.measured && map.positions.count < names.count {
      Thread.sleep(forTimeInterval: 0.12)
      map = query(names, folders: folders)
    }
    return map
  }

  static func query(_ names: [String], movingTo changes: [Pt] = [], folders: Bool = true) -> FinderFrames {
    #if FD_TEST
      return FinderFrames()
    #else
      guard names.count <= 2000, changes.isEmpty || changes.count == names.count,
        names.allSatisfy(Organizer.safe), Set(names).count == names.count,
        changes.allSatisfy({ p in [p.x, p.y].allSatisfy { $0.isFinite && abs($0) < 32767 } }),
        let script = NSAppleScript(source: source)
      else { return FinderFrames() }
      let args = NSAppleEventDescriptor.list()
      let labels = NSAppleEventDescriptor.list()
      let targets = NSAppleEventDescriptor.list()
      for name in names { labels.insert(NSAppleEventDescriptor(string: name), at: 0) }
      for point in changes {
        let row = NSAppleEventDescriptor.list()
        row.insert(NSAppleEventDescriptor(int32: Int32(point.x.rounded())), at: 0)
        row.insert(NSAppleEventDescriptor(int32: Int32(point.y.rounded())), at: 0)
        targets.insert(row, at: 0)
      }
      args.insert(labels, at: 0)
      args.insert(targets, at: 0)
      args.insert(NSAppleEventDescriptor(boolean: folders), at: 0)
      let event = NSAppleEventDescriptor(
        eventClass: AEEventClass(kASAppleScriptSuite),
        eventID: AEEventID(kASSubroutineEvent), targetDescriptor: nil,
        returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID))
      event.setParam(NSAppleEventDescriptor(string: "readpoints"), forKeyword: AEKeyword(keyASSubroutineName))
      event.setParam(args, forKeyword: AEKeyword(keyDirectObject))
      var error: NSDictionary?
      let result = script.executeAppleEvent(event, error: &error)
      guard error == nil, result.numberOfItems == 3,
        let own = result.atIndex(1), own.numberOfItems == names.count, let all = result.atIndex(2)
      else { return FinderFrames() }
      func decode(_ row: NSAppleEventDescriptor?) -> Pt? {
        guard let row, row.numberOfItems == 2, let x = row.atIndex(1)?.int32Value,
          let y = row.atIndex(2)?.int32Value, abs(Int(x)) < 32767, abs(Int(y)) < 32767
        else { return nil }
        return Pt(x: Int(x), y: Int(y))
      }
      var map = FinderFrames(measured: true)
      if let sizing = result.atIndex(3), sizing.numberOfItems == 3, let size = sizing.atIndex(1)?.int32Value,
        (16...128).contains(size)
      {
        map.metrics = FinderMetrics(
          icon: CGFloat(size), rightLabel: sizing.atIndex(2)?.booleanValue == true,
          automatic: sizing.atIndex(3)?.booleanValue == true)
      }
      var points = (0..<all.numberOfItems).compactMap { decode(all.atIndex($0 + 1)) }
      for (i, name) in names.enumerated() {
        if let p = decode(own.atIndex(i + 1)) {
          map.positions[name] = DesktopPoint(p)
          if folders {
            map.own.append(map.metrics.box(p))
            if let j = points.firstIndex(of: p) { points.remove(at: j) }
          }
        }
      }
      let bounds = Box(origin: .zero, size: Guides.current.screen)
      for point in points {
        let box = map.metrics.box(point)
        if bounds.intersects(box) { map.other.append(box) }
      }
      map.other.sort { a, b in
        if a.minY == b.minY { return a.minX < b.minX }
        return a.minY < b.minY
      }
      return map
    #endif
  }
}
