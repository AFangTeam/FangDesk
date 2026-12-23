import AppKit
import CryptoKit
import WebKit

/// The only bridge exposed to an individual trusted card is a 16 KiB JSON value.
/// No path, command, URL, clipboard, notification or calendar argument is accepted.
@MainActor final class CardStore: NSObject, WKScriptMessageHandlerWithReply {
  let key: String
  let prefs: UserDefaults
  init(file: URL, prefs: UserDefaults) {
    self.prefs = prefs
    key =
      "card." + SHA256.hash(data: Data(file.lastPathComponent.utf8)).map { String(format: "%02x", $0) }.joined()
  }
  func userContentController(
    _ controller: WKUserContentController, didReceive message: WKScriptMessage,
    replyHandler: @escaping (Any?, String?) -> Void
  ) {
    guard message.frameInfo.isMainFrame, message.name == "desk", let call = message.body as? [String: Any]
    else {
      replyHandler(nil, "unsupported")
      return
    }
    switch call["op"] as? String {
    case "get": replyHandler(prefs.string(forKey: key) ?? "null", nil)
    case "set":
      guard let value = call["value"] as? String, value.utf8.count <= 16384,
        (try? JSONSerialization.jsonObject(with: Data(value.utf8), options: .fragmentsAllowed)) != nil
      else {
        replyHandler(nil, "Expected JSON up to 16384 bytes.")
        return
      }
      prefs.set(value, forKey: key)
      replyHandler(true, nil)
    default: replyHandler(nil, "unknown command")
    }
  }
}
enum CardState { case loading, ready, failed }
@MainActor final class HTMLCard: NSObject, WKNavigationDelegate {
  let panel: NSPanel
  let web: LocalWeb
  var state: CardState = .loading
  var changed: (() -> Void)?
  private var started = false
  init(_ file: URL, _ box: Box, prefs: UserDefaults = .standard) throws {
    guard let html = String(data: try FD.read(file, maxBytes: 524288), encoding: .utf8),
      !html.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    else {
      throw SetupIssue("需要 UTF-8 的 HTML 组件。")
    }
    let c = WKWebViewConfiguration()
    c.websiteDataStore = .nonPersistent()
    c.preferences.javaScriptCanOpenWindowsAutomatically = false
    c.preferences.isElementFullscreenEnabled = false
    c.mediaTypesRequiringUserActionForPlayback = .all
    c.userContentController.addScriptMessageHandler(
      CardStore(file: file, prefs: prefs), contentWorld: .page, name: "desk")
    let script = """
      (() => {
        const send = body => window.webkit.messageHandlers.desk.postMessage(body);
        Object.defineProperty(window, 'FangDesk', {value: Object.freeze({
          load: async () => JSON.parse(await send({op:'get'})),
          save: value => send({op:'set',value:JSON.stringify(value)})
        })});
        ['dragover','drop'].forEach(type=>addEventListener(type,e=>{e.stopImmediatePropagation();e.preventDefault()},true));
      })();
      """
    c.userContentController.addUserScript(
      WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: true))
    web = LocalWeb(frame: Box(origin: .zero, size: box.size), configuration: c)
    panel = NSPanel(
      contentRect: Place.flip(box), styleMask: [.nonactivatingPanel, .borderless], backing: .buffered,
      defer: false)
    super.init()
    panel.backgroundColor = .clear
    panel.isOpaque = false
    panel.isReleasedWhenClosed = false
    panel.hidesOnDeactivate = false
    panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
    panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    panel.hasShadow = true
    panel.contentView = web
    web.navigationDelegate = self
    web.wantsLayer = true
    web.layer?.cornerRadius = 22
    web.layer?.masksToBounds = true
    web.underPageBackgroundColor = .clear
    web.loadHTMLString(
      """
      <!doctype html><meta charset="utf-8"><meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src data:; style-src 'unsafe-inline'; script-src 'unsafe-inline'; form-action 'none'; base-uri 'none'; connect-src 'none'; frame-src 'none'; object-src 'none'">
      \(html)
      """, baseURL: nil)
  }
  func webView(
    _ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
    decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
  ) {
    let allowed =
      !started && action.request.url?.absoluteString == "about:blank" && action.targetFrame?.isMainFrame == true
    if allowed { started = true }
    decisionHandler(allowed ? .allow : .cancel)
  }
  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
    state = .ready
    changed?()
  }
  func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
    state = .failed
    changed?()
  }
  func webView(
    _ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error
  ) {
    state = .failed
    changed?()
  }
  func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
    state = .failed
    changed?()
  }
  func stop() {
    changed = nil
    web.navigationDelegate = nil
    web.stopLoading()
    panel.orderOut(nil)
    web.configuration.userContentController.removeAllScriptMessageHandlers()
  }
}

extension Mountain {
  func chooseWallpaper(_ choice: WallpaperChoice) {
    plan.wallpaper = choice
    prefs.set(choice.rawValue, forKey: "wallpaperChoice")
    recenter()
  }
  func recenter() {
    prefs.removeObject(forKey: "manualPosition")
    refreshComposition(reset: true)
    updateMenu()
  }
  func refreshComposition(reset: Bool) {
    guard let scene = desktop.refresh(plan, obstacles: others) else { return }
    Ridge.active = scene.frame
    summit.plan = plan
    summit.scene = scene
    summit.backdrop = desktop.source
    summit.setAccessibilityLabel(summit.skyTitle + "，点按开始专注，拖入文案试读")
    if reset, !tiles.isEmpty {
      if !spot(.summit).pinned && !prefs.bool(forKey: "manualPosition") {
        saved.spots[Item.summit.rawValue]?.x = scene.frame.minX
        saved.spots[Item.summit.rawValue]?.y = scene.frame.minY
      }
      applyLayout()
      if let tile = tiles[.summit] { summit.syncHorizon(tile.frameOnDesk) }
      if focus.showing, let screen = tiles[.summit]?.screen { focus.scene.arrange(screen, summit) }
      summit.needsDisplay = true
      record()
      report()
    }
  }
  func reloadCards() {
    custom.forEach { $0.stop() }
    custom = []
    cardFailures = 0
    let files: [URL]
    do { files = try Profile.cards(in: FD.widgets) } catch {
      files = []
      cardFailures = 1
    }
    cardFailures += max(0, files.count - 8)
    for file in files.prefix(8) {
      do {
        let card = try HTMLCard(file, Box(x: 16, y: 50, width: 344, height: 164), prefs: prefs)
        card.changed = { [weak self] in
          self?.report()
          self?.updateMenu()
        }
        custom.append(card)
      } catch { cardFailures += 1 }
    }
    reposition()
    updateMenu()
  }
  func reposition() {
    var occupied = others + tiles.values.filter { $0.isVisible }.map { $0.frameOnDesk }
    capacityIssues = 0
    for card in custom {
      if prefs.bool(forKey: "hideHTML") {
        card.panel.orderOut(nil)
        continue
      }
      let origin = Box(x: (NSScreen.screens.first?.frame.width ?? 1920) - 360, y: 430, width: 344, height: 164)
      var frame = Place.locate(origin, occupied + shelf, limits: Place.screens)
      if !Place.fits(frame, occupied, 0.5) { frame = Place.locate(origin, occupied, limits: Place.screens) }
      guard Place.fits(frame, occupied, 0.5), Place.screens.contains(where: { $0.contains(frame) }) else {
        capacityIssues += 1
        card.panel.orderOut(nil)
        continue
      }
      occupied.append(frame)
      card.panel.setFrame(Place.flip(frame), display: true)
      if !card.panel.isVisible { card.panel.orderFrontRegardless() }
    }
    report()
  }
  func report(stopped: Bool = false) {
    guard ready, let active = FD.active, let scene = summit.scene else { return }
    let frame = tiles[.summit]?.frameOnDesk ?? scene.frame
    let fails = cardFailures + custom.filter { $0.state == .failed }.count
    let loading = custom.contains { $0.state == .loading }
    let needsSpace = capacityIssues > 0
    let missingHTML = plan.mode == .create && custom.isEmpty
    let status =
      stopped ? "stopped" : loading ? "loading" : fails > 0 || needsSpace || missingHTML ? "attention" : "ready"
    let record: [String: Any] = [
      "version": FD.version, "profile": active.id, "session": runtimeID,
      "pid": ProcessInfo.processInfo.processIdentifier,
      "timestamp": Int(Date().timeIntervalSince1970), "status": status,
      "mode": plan.mode.rawValue, "wallpaper": plan.wallpaper.rawValue,
      "mountainLayer": desktop.covered && !stopped,
      "analysis": scene.ridge ? "mountain" : scene.analyzed ? "local" : "fallback",
      "motif": scene.motif.rawValue, "elementVisible": tiles[.summit]?.isVisible == true && !stopped,
      "anchor": [
        Int(frame.midX.rounded()),
        Int((frame.minY + frame.height * (summit.horizon ? 236.0 : 222.0) / 344.0).rounded()),
      ],
      "hiddenByViewer": prefs.bool(forKey: "hideHTML"),
      "visibleCards": custom.filter { $0.panel.isVisible && $0.state == .ready }.count,
      "failedCards": fails, "noRoom": capacityIssues, "mountainAligned": summit.horizon,
    ]
    try? FD.write(record, to: active.folder.appendingPathComponent("status.json"))
  }
}

func glyph(_ name: String, _ x: Double, _ y: Double, _ size: Double, _ fg: NSColor) {
  guard
    let icon = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(
      .init(pointSize: size, weight: .semibold))?.withSymbolConfiguration(.init(paletteColors: [fg]))
  else { return }
  icon.draw(
    in: Box(
      x: x - icon.size.width / 2, y: y - icon.size.height / 2, width: icon.size.width, height: icon.size.height),
    from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
}
