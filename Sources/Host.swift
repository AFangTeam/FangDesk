import AppKit
import CryptoKit
import WebKit

/// Per-card local state plus a single optional, explicitly configured project port.
/// No path, command, URL, clipboard or calendar argument is accepted from HTML.
@MainActor final class CardStore: NSObject, WKScriptMessageHandlerWithReply {
  let key: String
  let prefs: UserDefaults
  let port: ProjectPort?
  var onFault: (() -> Void)?
  init(file: URL, prefs: UserDefaults, port: Port?, root: URL?) {
    self.port = port.map { ProjectPort($0, root: root ?? FD.home.appendingPathComponent("Ports")) }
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
    case "fault":
      onFault?()
      replyHandler(true, nil)
    case "project", "request", "receipt":
      guard let port else {
        replyHandler(nil, "no connected project")
        return
      }
      do {
        let result: [String: Any]
        if call["op"] as? String == "project" {
          result = port.state()
        } else if call["op"] as? String == "receipt" {
          result = port.receipt(call["id"] as? String ?? "")
        } else {
          guard let web = message.webView as? LocalWeb, web.window?.isVisible == true, web.takeGesture() else {
            replyHandler(nil, "click the card to request a project action")
            return
          }
          result = try port.send {
            let dialog = NSAlert()
            dialog.messageText = port.spec.label ?? L10n.text("本地项目操作")
            dialog.informativeText = L10n.text("只向 %1$@ 发送一次 %2$@ 请求。有效期 30 秒。", String(describing: port.spec.id), String(describing: port.spec.action ?? ""))
            dialog.addButton(withTitle: L10n.text("取消"))
            dialog.addButton(withTitle: L10n.text("确认发送"))
            return dialog.runModal() == .alertSecondButtonReturn
          }
        }
        let body = try JSONSerialization.data(withJSONObject: result)
        replyHandler(String(decoding: body, as: UTF8.self), nil)
      } catch { replyHandler(nil, "local project unavailable") }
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
  let spec: CardSpec
  let panel: NSPanel
  let web: LocalWeb
  var state: CardState = .loading
  var changed: (() -> Void)?
  private var started = false
  init(
    _ file: URL, _ box: Box, prefs: UserDefaults = .standard, definition: CardSpec? = nil, portRoot: URL? = nil
  ) throws {
    let spec = definition ?? CardSpec(file: file.lastPathComponent, size: .medium)
    self.spec = spec
    guard box.size == spec.size.points && spec.file == file.lastPathComponent else {
      throw SetupIssue(L10n.text("卡片尺寸或名称不匹配。"))
    }
    guard let html = String(data: try FD.read(file, maxBytes: 524288), encoding: .utf8),
      !html.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    else {
      throw SetupIssue(L10n.text("需要 UTF-8 的 HTML 组件。"))
    }
    let c = WKWebViewConfiguration()
    c.websiteDataStore = .nonPersistent()
    c.preferences.javaScriptCanOpenWindowsAutomatically = false
    c.preferences.isElementFullscreenEnabled = false
    c.mediaTypesRequiringUserActionForPlayback = .all
    let store = CardStore(file: file, prefs: prefs, port: spec.project, root: portRoot)
    c.userContentController.addScriptMessageHandler(store, contentWorld: .page, name: "desk")
    let script = """
      (() => {
        const send = body => window.webkit.messageHandlers.desk.postMessage(body);
        // Report the fact of failure only, never the error or the viewer's content.
        const fault = () => send({op:'fault'}).catch(()=>{});
        addEventListener('error',fault,{once:true});
        addEventListener('unhandledrejection',fault,{once:true});
        Object.defineProperty(window, 'FangDesk', {value: Object.freeze({
          load: async () => JSON.parse(await send({op:'get'})),
          save: value => send({op:'set',value:JSON.stringify(value)}),
          project: async () => JSON.parse(await send({op:'project'})),
          request: async () => JSON.parse(await send({op:'request'})),
          receipt: async id => JSON.parse(await send({op:'receipt',id}))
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
    store.onFault = { [weak self] in
      self?.state = .failed
      self?.changed?()
    }
    panel.backgroundColor = .clear
    panel.isOpaque = false
    panel.isReleasedWhenClosed = false
    panel.hidesOnDeactivate = false
    panel.level = DesktopLevel.tile
    panel.collectionBehavior = [.stationary, .ignoresCycle]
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
      <style id="fangdesk-theme">\(DeskTheme.current.css)</style>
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
    guard state != .failed else { return }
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
    guard !applyingDesktop, previewPanel == nil, folderReview == nil, desktop.onTarget else { return }
    #if !FD_TEST
      if choice != .keep || Organizer.exists(pictureChange.ledger) {
        let dialog = NSAlert()
        dialog.messageText = choice == .keep ? L10n.text("恢复原系统壁纸？") : L10n.text("更改当前桌面的系统壁纸？")
        dialog.informativeText = L10n.text("仅处理当前主屏，退出后仍保留。可从菜单栏还原。")
        dialog.addButton(withTitle: L10n.text("继续"))
        dialog.addButton(withTitle: L10n.text("取消"))
        guard dialog.runModal() == .alertFirstButtonReturn, desktop.onTarget else { return }
      }
      applyingDesktop = true
      defer {
        applyingDesktop = false
        updateMenu()
        report()
      }
      if choice == .keep {
        do { _ = try pictureChange.restore() } catch {
          notifyFolders(L10n.text("已保留当前壁纸"), detail: error.localizedDescription)
          return
        }
      }
    #endif
    plan.wallpaper = choice
    recenter()
    #if !FD_TEST
      applySystemPicture()
    #endif
    prefs.set(plan.wallpaper.rawValue, forKey: "wallpaperChoice")
    report()
  }
  func constrainClock() {
    let frame = Ridge.target
    var s = spot(.summit)
    s.x = frame.minX
    s.y = frame.minY
    s.width = 344
    s.pinned = true
    saved.spots[Item.summit.rawValue] = s
    tiles[.summit]?.locked = true
  }
  func recenter() {
    refreshComposition(reset: true)
    updateMenu()
  }
  func refreshComposition(reset: Bool) {
    guard !ready || desktop.onTarget else { return }
    var request = plan
    if let preferred = Looks.current.spec.motif { request.motif = preferred }
    if let lines = Looks.current.spec.skyLines { request.skyLines = lines }
    guard let scene = desktop.refresh(request, obstacles: others) else { return }
    Ridge.active = scene.clockFrame
    summit.plan = plan
    summit.scene = scene
    summit.detached = scene.field != nil
    summit.backdrop = desktop.source
    summit.setAccessibilityLabel(
      summit.skyTitle + "，" + summit.primaryTitle + (plan.enablesReading ? L10n.text("，拖入文案试读") : ""))
    for tile in tiles.values { tile.inside.needsDisplay = true }
    let css = DeskTheme.current.css
    for card in custom {
      card.web.callAsyncJavaScript(
        "document.querySelector('#fangdesk-theme').textContent=css", arguments: ["css": css], in: nil,
        in: .page, completionHandler: nil)
    }
    if reset, !tiles.isEmpty {
      constrainClock()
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
    let ordered =
      plan.version == 2
      ? (plan.cards ?? []).compactMap { def in files.first(where: { $0.lastPathComponent == def.file }) }
      : files
    if plan.version == 2 {
      cardFailures += abs(ordered.count - (plan.cards ?? []).count) + abs(files.count - ordered.count)
    }
    for file in ordered.prefix(8) {
      do {
        let definition = plan.cards?.first(where: { $0.file == file.lastPathComponent })
        let card = try HTMLCard(
          file, Box(origin: Pt(x: 16, y: 50), size: definition?.size.points ?? CardSize.medium.points),
          prefs: prefs, definition: definition)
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
    if plan.version == 2 {
      applyRails()
      return
    }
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
    let frame = tiles[.summit]?.isVisible == true ? (tiles[.summit]?.frameOnDesk ?? scene.frame) : scene.frame
    let fails = cardFailures + custom.filter { $0.state == .failed }.count
    let loading = loadingAlbum || custom.contains { $0.state == .loading }
    let needsSpace = capacityIssues > 0
    let missingHTML = plan.version == 1 && plan.mode == .create && custom.isEmpty
    let required = !layoutIssues.isEmpty
    let center = Guides.current.screen.width / 2
    let clockShown = tiles[.summit]?.isVisible == true && !stopped
    let artwork = skyLayer.receipt(scene, active: clockShown && desktop.onTarget && !summit.sceneVisible && !summit.reading)
    let onAxis =
      abs(frame.midX - center) <= 0.5 && (!focus.showing || abs(focus.scene.sun.frame.midX - center) <= 0.5)
    let visual =
      loading
      ? "loading"
      : fails > 0 || needsSpace || missingHTML || required || (clockShown && !onAxis) ? "attention" : "ready"
    let status: String
    if stopped {
      status = "stopped"
    } else if opening {
      status = "loading"
    } else if !desktop.onTarget {
      status = "away"
    } else if styleStatus == "rejected" {
      status = "attention"
    } else if previewPanel != nil {
      status = "preview"
    } else if applyingDesktop {
      status = folderState == "restoring" ? "restoring" : "applying"
    } else if ["cancelled", "restored"].contains(folderState) {
      status = folderState
    } else if ["partial", "attention"].contains(folderState) {
      status = "attention"
    } else if folderState == "review" || nativeState.wallpaper == "review" {
      status = "review"
    } else if !nativeState.wallpaperOK || folderState == "deferred"
      || (plan.folders != nil && (folderState != "positioned" || !nativeState.complete))
    {
      status = "attention"
    } else {
      status = visual
    }
    let record: [String: Any] = [
      "chapters": plan.stages.map { $0.rawValue }.sorted(), "primaryAction": (plan.action ?? .focus).rawValue,
      "folderState": folderState, "folderDetail": folderDetail,
      "layout": layoutReport(),
      "workspace": desktop.isolated ? "single-space" : "legacy",
      "onSelectedDesktop": desktop.onTarget && !stopped,
      "supplements": supplements.map(\.styleKey).sorted(),
      "albumSource": picture.sourceKind, "albumCount": picture.indices.count,
      "albumUnavailable": albumUnavailable,
      "albumVisible": tiles[.picture]?.isVisible == true && !stopped,
      "folderShortcuts": 0, "nativeDesktop": nativeState.report, "desktopReady": status == "ready",
      "theme": activeLook, "themeState": styleStatus, "cardReload": cardReload,
      "styledWidgets": Looks.current.spec.widgets.keys.sorted(),
      "focusCenterX": focus.showing ? Int(focus.scene.sun.frame.midX.rounded()) : -1,
      "visualReady": visual == "ready" && !opening && !stopped && desktop.onTarget && previewPanel == nil
        && styleStatus != "rejected",
      "annualVisible": tiles[.wishes]?.isVisible == true && !stopped,
      "cardSizes": custom.filter { $0.panel.isVisible }.map { $0.spec.size.rawValue },
      "omitted": compacted.map { $0.title }.sorted() + omittedHTML,
      "version": FD.version, "profile": active.id, "session": runtimeID,
      "pid": ProcessInfo.processInfo.processIdentifier,
      "timestamp": Int(Date().timeIntervalSince1970), "status": status,
      "mode": plan.mode.rawValue, "wallpaper": plan.wallpaper.rawValue,
      "mountainLayer": desktop.covered && !stopped,
      "analysis": scene.ridge ? "mountain" : scene.analyzed ? "local" : "fallback",
      "motif": scene.motif.rawValue, "elementVisible": artwork["visible"] as? Bool ?? false,
      "clockCenterX": clockShown ? frame.midX : -1, "screenCenterX": center,
      "clockCentered": clockShown && onAxis,
      "skyChoices": clockShown ? scene.selectable.map(\.rawValue) : [],
      "skyRecommendation": clockShown ? scene.recommended.rawValue : "",
      "skyAdjusted": clockShown && scene.adjusted,
      "anchor": [Int(scene.anchor.x.rounded()), Int(scene.anchor.y.rounded())],
      "artwork": artwork,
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
