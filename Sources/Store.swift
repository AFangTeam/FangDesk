import Darwin
import Foundation

struct Goal: Codable, Equatable {
  var title: String
  var count: Int
  var target: Int
}
struct Goals: Codable, Equatable {
  var goals = [
    Goal(title: "拍出 24 支代表作", count: 4, target: 24),
    Goal(title: "亲手造 12 件实物作品", count: 2, target: 12),
    Goal(title: "户外徒步 / 跑步", count: 36, target: 300),
  ]
  var words = ["聚焦", "造物", "出发", "留白"]
  var focus = 0
  var weeks = [3, 1, 2, 3] + Array(repeating: 0, count: 48)
  mutating func increment(_ index: Int) {
    guard goals.indices.contains(index), goals[index].count < goals[index].target else { return }
    goals[index].count += 1
    let week =
      weeks.firstIndex(of: 0)
      ?? min(51, (Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1) / 7)
    weeks[week] = min(3, weeks[week] + 1)
  }
  mutating func cycle() { focus = (focus + 1) % words.count }
  func checked() throws -> Self {
    guard goals.count == 3,
      goals.allSatisfy({
        !$0.title.isEmpty && $0.title.count <= 48 && (1...99999).contains($0.target)
          && (0...$0.target).contains($0.count)
      }),
      words.indices.contains(focus), words.count == 4, words.allSatisfy({ !$0.isEmpty && $0.count <= 16 }),
      weeks.count == 52, weeks.allSatisfy({ (0...3).contains($0) })
    else {
      throw NSError(domain: "Goals", code: 1, userInfo: [NSLocalizedDescriptionKey: "请检查目标、进度、四个关键词及 52 周数据"])
    }
    return self
  }
}
struct Store {
  static var shared: Store { Store(url: FD.directory.appendingPathComponent("goals.json")) }
  let url: URL
  func read() throws -> Goals {
    try JSONDecoder().decode(Goals.self, from: FD.read(url, maxBytes: 65536)).checked()
  }
  @discardableResult func update(_ edit: (inout Goals) throws -> Void) throws -> Goals {
    let folder = url.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let fd = open(folder.path, O_RDONLY)
    guard fd >= 0 else { throw CocoaError(.fileReadNoPermission) }
    defer { close(fd) }
    guard flock(fd, LOCK_EX) == 0 else { throw CocoaError(.fileWriteUnknown) }
    let exists = FileManager.default.fileExists(atPath: url.path)
    var value = exists ? try read() : Goals()
    let old = value
    try edit(&value)
    if !exists || old != value {
      let enc = JSONEncoder()
      enc.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
      try enc.encode(value.checked()).write(to: url, options: .atomic)
    }
    return value
  }
}
