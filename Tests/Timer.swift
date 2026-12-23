import AppKit

extension Mountain {
  /// Optional real-time test. It opens no window and never reads the user's calendar or desktop.
  func wallClockRun() async {
    let domain = "local.FangDesk.qa." + UUID().uuidString
    let store = UserDefaults(suiteName: domain)!
    let minutes = CommandLine.arguments.contains("--long") ? 25 : 5
    let watch = ContinuousClock()
    let started = watch.now
    summit.prepare(store)
    summit.yearWords = "拾光   信任   自在   相伴"
    var ends = 0
    summit.effect = { finished in if finished { ends += 1 } }
    summit.begin(minutes)
    assertDesk("real time countdown began", summit.remaining > Double(minutes * 60 - 1))
    while !summit.finale && watch.now - started < .seconds(minutes * 60 + 10) {
      try? await Task.sleep(nanoseconds: 250_000_000)
      summit.pulse()
    }
    let elapsed = watch.now - started
    print("elapsed", elapsed)
    assertDesk(
      "\(minutes) real minutes to 2027",
      ends == 1 && summit.finale && !summit.demo && elapsed >= .seconds(minutes * 60)
        && elapsed < .seconds(minutes * 60 + 10))
    let words = FocusWords(frame: Box(x: 0, y: 0, width: 1470, height: 353))
    words.canvas = Box(x: 0, y: 0, width: 1470, height: 956)
    words.finale = summit.yearWords
    if let path = CommandLine.arguments.last, path.hasSuffix(".jpg") {
      do {
        try snapshot(URL(fileURLWithPath: path), size: words.canvas.size) {
          FocusArt.backdrop(
            words.canvas, image: NSImage(contentsOf: resource("simon-berger-twukN12EN7c-unsplash", "jpg")),
            dusk: true, amount: 1)
          words.paint()
        }
      } catch {
        print(error)
        exit(1)
      }
    }
    try? await Task.sleep(nanoseconds: 10_250_000_000)
    summit.pulse()
    assertDesk("returns to clock after finale", !summit.finale && !summit.timing && ends == 1)
    store.removePersistentDomain(forName: domain)
    exit(0)
  }
}
