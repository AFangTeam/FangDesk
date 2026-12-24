import AppKit
import WebKit

@MainActor func checkPersonalCards(_ dest: URL, examples: URL) async throws {
  let prefs = UserDefaults(suiteName: "FangDeskTest." + UUID().uuidString)!
  func load(_ name: String, _ size: CardSize = .medium) async throws -> HTMLCard {
    let spec = CardSpec(file: name + ".html", size: size)
    let card = try HTMLCard(
      examples.appendingPathComponent(spec.file), Box(x: 32, y: 36, width: size.points.width, height: size.points.height),
      prefs: prefs, definition: spec)
    try await waitForCard(card)
    let fits = try await card.web.evaluateJavaScript(
      "document.documentElement.scrollWidth <= innerWidth && document.documentElement.scrollHeight <= innerHeight")
    assertDesk(name + " WKWebView intrinsic size", fits as? Bool == true)
    return card
  }
  func photo(_ card: HTMLCard, _ name: String) async throws {
    let config = WKSnapshotConfiguration()
    config.snapshotWidth = 688
    let image = try await card.web.takeSnapshot(configuration: config)
    try NSBitmapImageRep(data: image.tiffRepresentation!)!.representation(using: .png, properties: [:])!
      .write(to: dest.appendingPathComponent(name + ".png"))
  }
  let train = try await load("NextTrain")
  defer { train.stop() }
  _ = try await train.web.evaluateJavaScript("""
    Date.now=()=>new Date(2026,11,24,17,16,0).getTime();
    document.dispatchEvent(new Event("visibilitychange"))
    """)
  try await photo(train, "next-train")
  let values = try await train.web.callAsyncJavaScript(
    """
    const time=()=>document.querySelector('time').textContent;
    const a=time();
    document.querySelector('button').click();
    const b=time();
    const ok=!window.dispatchEvent(new CustomEvent('fangdeskactivate',{cancelable:true}));
    const c=time();
    Date.now=()=>new Date(2026,11,25,21,0).getTime();
    document.dispatchEvent(new Event('visibilitychange'));
    return [a,b,ok?c:'failed',time(),document.querySelector('#leave').textContent];
    """, arguments: [:], in: nil, contentWorld: .page)
  assertDesk("train lead time, next departure, linked reset and weekend", values as? [String] ==
    ["17:30","17:52","17:30","07:34","12月28日最晚出门"])
  let bag = try await load("Pack")
  let before = try await bag.web.evaluateJavaScript("document.querySelector('#progress').textContent")
  assertDesk("pack starts empty", before as? String == "0 / 4")
  let items = try await bag.web.callAsyncJavaScript(
    """
    for (const i of [0,1,1,2]) await toggle(i);
    const linked=!window.dispatchEvent(new CustomEvent('fangdeskactivate',{cancelable:true}));
    const result=document.querySelector('#progress').textContent;
    document.querySelector('#progress').click();
    return [linked ? result : 'failed',document.querySelector('#progress').textContent];
    """, arguments: [:], in: nil, contentWorld: .page)
  assertDesk("pack check, undo and linked filter", items as? [String] == ["还差 2","2 / 4"])
  try await photo(bag,"pack")
  bag.stop()
  let again = try await load("Pack")
  defer { again.stop() }
  let restored = try await again.web.callAsyncJavaScript(
    """
    for(let i=0; i<50 && document.querySelector('#items button').disabled; i++){
      await new Promise(r=>setTimeout(r,30));
    }
    const restored=Array.from(document.querySelectorAll('#items button'),b=>b.getAttribute("aria-pressed")).join(",");
    const now=Date.now();
    Date.now=()=>now+86400000;
    document.dispatchEvent(new Event("visibilitychange"));
    return [restored, document.querySelector('#progress').textContent];
    """, arguments: [:], in: nil, contentWorld: .page)
  assertDesk("saved pack reopens and resets on a new day", restored as? [String] == ["true,false,true,false","0 / 4"])
  let letter = try await load("Letter", .large)
  defer { letter.stop() }
  try await photo(letter, "letter")
  let absent = try await letter.web.evaluateJavaScript("document.querySelector('.body').childElementCount")
  assertDesk("letter starts folded", absent as? Int == 0)
  let night = dest.appendingPathComponent("night-mail.png")
  try dusk(night, stars: true)
  let size = CGSize(width: 1280, height: 720)
  var plan = DeskPlan(version: 2, mode: .gift, wallpaper: .keep)
  plan.action = .card
  plan.target = "Letter.html"
  plan.motif = .ink
  plan.skyLines = [[[34,43],[73,5],[48,64],[34,43]], [[48,64],[73,5],[56,85],[48,64]]]
  let sky = SkySample(night, canvas: size, detectFaces: false)!
  let scene = Composition.build(size: size, plan: plan, original: false, sample: sky)
  assertDesk("an original silhouette can open a private note", scene.motif == .ink && scene.field != nil)
  guard let field = scene.field else { return }
  let host = Mountain()
  host.plan = plan
  host.summit.scene = scene
  host.summit.plan = plan
  host.summit.detached = true
  host.summit.primaryAction = { [weak host] in host?.performSky($0) }
  host.custom = [letter]
  letter.panel.orderFrontRegardless()
  host.skyLayer.place(field, summit: host.summit, menu: { NSMenu() })
  defer { host.skyLayer.hide() }
  assertDesk("paper plane accepts press", host.skyLayer.target.accessibilityPerformPress())
  for _ in 0..<50 {
    if !host.summit.note.isEmpty { break }
    try await Task.sleep(nanoseconds: 40_000_000)
  }
  let open = try await letter.web.evaluateJavaScript("document.querySelector('.body').childElementCount")
  assertDesk("AppKit action reaches correct web card", open as? Int == 4 && host.summit.note == "看一眼联动卡片")
  try await Task.sleep(nanoseconds: 520_000_000)
  let readable = try await letter.web.evaluateJavaScript("""
    (()=>{const box=document.querySelector('.note'),style=getComputedStyle(box);
      return box.clientHeight >= 340 && style.opacity==='1' && style.visibility==='visible' &&
        Array.from(box.querySelectorAll('.body span')).every(s=>s.getBoundingClientRect().bottom<275)})()
    """)
  assertDesk("letter can be read without animation completing", readable as? Bool == true)
  try await photo(letter, "letter-open")
  let closed = try await letter.web.evaluateJavaScript(
    "document.querySelector('button').click();document.querySelector('.body').childElementCount")
  assertDesk("letter folds and removes the visible copy", closed as? Int == 0)
}
