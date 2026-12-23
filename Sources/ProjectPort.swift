import Foundation

/// A viewer-selected local project exports a small public view, never its source or credentials.
/// It decides whether to consume an expiring, parameterless request.
final class ProjectPort {
  let spec: Port
  let root: URL
  let clock: () -> TimeInterval
  var issued = [String: TimeInterval]()
  init(_ port: Port, root: URL, clock: @escaping () -> TimeInterval = { Date().timeIntervalSince1970 }) {
    self.spec = port
    self.root = root
    self.clock = clock
  }
  private var folder: URL { root.appendingPathComponent(spec.id) }
  private func json(_ url: URL) -> [String: Any]? {
    guard Port.permitted(spec.id), FD.isFolder(root), FD.isFolder(folder),
      let data = try? FD.read(url, maxBytes: 16384),
      let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
      obj["version"] as? Int == 1
    else { return nil }
    return obj
  }
  func state() -> [String: Any] {
    guard let info = json(folder.appendingPathComponent("state.json")),
      let stamp = info["updated"] as? Double,
      let value = info["value"] as? [String: Any]
    else { return ["status": "offline"] }
    let age = clock() - stamp
    let online = age >= -10 && age <= 120
    let available = spec.action.map { (info["actions"] as? [String] ?? []).contains($0) } ?? false
    return [
      "status": online ? "ready" : "stale", "updated": stamp, "value": value,
      "enabled": online && available, "lastRequest": (info["lastRequest"] as? String) ?? "",
    ]
  }
  func send(consent: () -> Bool) throws -> [String: Any] {
    guard let action = spec.action, Port.permitted(action), state()["enabled"] as? Bool == true
    else { return ["status": "unavailable"] }
    issued = issued.filter { clock() - $0.value <= 60 }
    guard issued.isEmpty else { return ["status": "pending"] }
    guard consent() else { return ["status": "declined"] }
    let dst = folder.appendingPathComponent("Requests")
    guard state()["enabled"] as? Bool == true, FD.isFolder(dst) else { return ["status": "unavailable"] }
    let id = UUID().uuidString
    let time = clock()
    let obj: [String: Any] = ["version": 1, "id": id, "action": action, "expires": Int(time + 30)]
    let data = try JSONSerialization.data(withJSONObject: obj)
    try data.write(to: dst.appendingPathComponent(id + ".json"), options: .withoutOverwriting)
    issued[id] = time
    return ["status": "queued", "id": id]
  }
  func receipt(_ id: String) -> [String: Any] {
    guard let t = issued[id], UUID(uuidString: id)?.uuidString == id else { return ["status": "unknown"] }
    if clock() - t > 30 {
      issued.removeValue(forKey: id)
      return ["status": "timeout"]
    }
    let dst = folder.appendingPathComponent("Replies")
    guard FD.isFolder(dst), let reply = json(dst.appendingPathComponent(id + ".json")),
      reply["id"] as? String == id, reply["action"] as? String == spec.action
    else { return ["status": "pending"] }
    if reply["ok"] as? Bool == false {
      issued.removeValue(forKey: id)
      return ["status": "failed"]
    }
    let now = state()
    guard reply["ok"] as? Bool == true, now["status"] as? String == "ready",
      now["lastRequest"] as? String == id, (now["updated"] as? Double ?? 0) >= floor(t)
    else { return ["status": "unverified"] }
    issued.removeValue(forKey: id)
    return ["status": "confirmed", "value": now["value"] as? [String: Any] ?? [:]]
  }
}
