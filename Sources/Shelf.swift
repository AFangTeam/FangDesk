import AppKit
import SwiftUI

/// Shelf entries are *references*. They never go through the file-move API.
struct DeskReference: Identifiable {
  let url: URL, stamp: EntryStamp
  let directory: Bool, bin: Int
  var id: URL { url }
  var name: String { url.lastPathComponent }
  var opensDirectly: Bool {
    directory
      || [
        "jpg", "jpeg", "gif", "png", "heic", "webp", "tiff", "pdf", "txt", "md", "rtf", "mp4", "m4v",
        "mov", "wav", "mp3", "m4a", "aac",
      ].contains(url.pathExtension.lowercased())
  }
}
extension Organizer {
  func reference(_ url: URL) -> DeskReference? {
    let name = url.lastPathComponent
    guard Self.safe(name),
      url.deletingLastPathComponent().standardizedFileURL.path == desktop.standardizedFileURL.path
    else { return nil }
    if let stamp = candidate(url) {
      return DeskReference(url: url, stamp: stamp, directory: false, bin: bucket(for: name))
    }
    guard
      !["app", "bundle", "pkg", "download", "photoslibrary", "framework"].contains(
        url.pathExtension.lowercased()),
      let stamp = EntryStamp(url, directory: true),
      let meta = try? url.resourceValues(forKeys: [
        .isHiddenKey, .isPackageKey, .isSymbolicLinkKey, .isAliasFileKey,
      ]),
      meta.isHidden != true, meta.isPackage != true, meta.isSymbolicLink != true, meta.isAliasFile != true
    else { return nil }
    let bin =
      specs.firstIndex {
        $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame
          || $0.keywords?.contains(where: { name.localizedCaseInsensitiveContains($0) }) == true
      } ?? 1
    return DeskReference(url: url, stamp: stamp, directory: true, bin: bin)
  }
  func references(in bin: Int) throws -> [DeskReference] {
    _ = try rootID()
    guard specs.indices.contains(bin) else { throw SetupIssue("未找到分类。") }
    let urls = try fm.contentsOfDirectory(
      at: desktop, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
    return urls.compactMap { reference($0) }.filter { $0.bin == bin }.sorted {
      if $0.directory != $1.directory { return $0.directory }
      return $0.name.localizedStandardCompare($1.name) == .orderedAscending
    }
  }
}

@MainActor final class ShelfItem: NSView {
  var name = ""
  var open: (() -> Void)?
  var icon: NSImage?
  var over = false
  private var tracker: NSTrackingArea?
  override var isFlipped: Bool { true }
  nonisolated static func box(_ anchors: [Pt], _ i: Int) -> Box {
    let w = min(130, anchors[1].x - anchors[0].x - 12)
    return Box(x: anchors[i].x - w / 2, y: anchors[i].y - w / 2, width: w, height: w + 18)
  }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func mouseDown(with e: NSEvent) { if e.clickCount == 1 { open?() } }
  override func accessibilityPerformPress() -> Bool {
    open?()
    return true
  }
  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    if let tracker { removeTrackingArea(tracker) }
    let area = NSTrackingArea(
      rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
    tracker = area
    addTrackingArea(area)
  }
  override func mouseEntered(with e: NSEvent) {
    over = true
    needsDisplay = true
  }
  override func mouseExited(with e: NSEvent) {
    over = false
    needsDisplay = true
  }
  override func draw(_ dirtyRect: NSRect) {
    guard let icon else { return }
    let w = bounds.width
    let box = Box(x: 0, y: over ? -3 : 0, width: w, height: w)
    icon.draw(
      in: box, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true,
      hints: [.interpolation: NSImageInterpolation.high.rawValue])
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.9)
    shadow.shadowBlurRadius = 3
    shadow.shadowOffset = NSSize(width: 0, height: -1.5)
    shadow.set()
    label(name, w / 2, w * 0.99, 17, .white, .semibold, 0.5, false, w - 4)
  }
}

struct ShelfBrowser: View {
  let title: String
  let entries: [DeskReference]
  let choose: (DeskReference, Bool) -> Void
  @State private var query = ""
  var body: some View {
    let filtered = entries.filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text(title).font(.headline)
        Spacer()
        Text("\(entries.count) 项").foregroundStyle(.secondary)
      }
      TextField("搜索本组", text: $query).textFieldStyle(.roundedBorder)
      if filtered.isEmpty {
        Text(entries.isEmpty ? "这里暂时没有可显示的桌面项目。" : "没有匹配的项目。")
          .foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
      } else {
        ScrollView {
          LazyVStack(alignment: .leading, spacing: 6) {
            ForEach(filtered) { entry in
              HStack(spacing: 9) {
                Button {
                  choose(entry, !entry.opensDirectly)
                } label: {
                  HStack {
                    Image(systemName: entry.directory ? "folder.fill" : "doc")
                      .foregroundStyle(entry.directory ? Color.accentColor : Color.secondary)
                    Text(entry.name).lineLimit(1).truncationMode(.middle)
                    Spacer()
                  }.contentShape(Rectangle()).frame(height: 25)
                }.buttonStyle(.plain).help(entry.opensDirectly ? "打开原件" : "在访达中显示")
                Button {
                  choose(entry, true)
                } label: {
                  Image(systemName: "magnifyingglass")
                }
                .buttonStyle(.borderless).help("在访达中显示").accessibilityLabel("在访达中显示")
              }
            }
          }.padding(.trailing, 10)
        }
      }
      Divider()
      Text("仅查看原件，不移动。点放大镜在访达中定位。").font(.caption).foregroundStyle(.secondary)
    }.padding(16).frame(width: 364, height: 332)
  }
}

extension Mountain {
  func browseShelf(_ index: Int, anchor: NSView) {
    guard let engine = folderEngine, engine.specs.indices.contains(index), desktop.onTarget else { return }
    shelfPopover?.close()
    if let link = engine.specs[index].shortcut {
      guard let url = FileManager.default.urls(for: link.directory, in: .userDomainMask).first,
        FD.isFolder(url), NSWorkspace.shared.open(url)
      else {
        notifyFolders("暂时打不开这个文件夹", detail: "请检查目录是否可用。没有移动或创建任何文件。")
        return
      }
      return
    }
    if !prefs.bool(forKey: "browseConsent") {
      let a = NSAlert()
      a.messageText = "查看桌面上的原文件和文件夹？"
      a.informativeText = "只在本机按名称和类型分组。不会读取子文件夹内容，移动文件或向 Agent 发送文件名。"
      a.addButton(withTitle: "允许查看")
      a.addButton(withTitle: "取消")
      guard a.runModal() == .alertFirstButtonReturn else { return }
    }
    do {
      let entries = try engine.references(in: index)
      prefs.set(true, forKey: "browseConsent")
      let pop = NSPopover()
      let list = ShelfBrowser(title: engine.specs[index].name, entries: entries) { [weak self] entry, reveal in
        self?.shelfPopover?.close()
        guard engine.reference(entry.url)?.stamp == entry.stamp else {
          self?.notifyFolders("项目已变化", detail: "请重新打开分类，再选择文件。")
          return
        }
        if reveal || !entry.opensDirectly || !NSWorkspace.shared.open(entry.url) {
          NSWorkspace.shared.activateFileViewerSelecting([entry.url])
        }
      }
      pop.contentViewController = NSHostingController(rootView: list)
      pop.contentSize = CGSize(width: 364, height: 332)
      pop.behavior = .transient
      shelfPopover = pop
      NSApp.activate(ignoringOtherApps: true)
      pop.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .minY)
      pop.contentViewController?.view.window?.makeKey()
    } catch {
      notifyFolders("无法读取桌面", detail: "请检查「系统设置 › 隐私与安全性 › 文件与文件夹」中的桌面权限。原文件没有移动。")
    }
  }
}
