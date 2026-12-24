import AppKit
import CryptoKit
import Darwin
import ImageIO

/// No photo library, cloud download or background discovery. Only explicitly previewed images may be displayed after the move.
/// A new search is allowed only by the album checkbox in the local confirmation sheet.
struct AlbumRef: Codable, Equatable {
  let source: EntryStamp
  let child: String?
  let image: EntryStamp
  // Bind the local choice to the previewed bytes, even for edits that preserve timestamps.
  var digest = Data()
  var address: AlbumRef { AlbumRef(source: source, child: child, image: image) }
}
struct LocalAlbum {
  let photos: [Data]
  let refs: [AlbumRef]
  static let empty = Self(photos: [], refs: [])
  static let formats = ["jpg", "jpeg", "png", "heic", "heif", "webp", "tiff", "tif", "avif"]
  static func permitted(_ name: String) -> Bool {
    guard Organizer.safe(name) else { return false }
    let privateWords = [
      "截屏", "屏幕快照", "截图", "付款", "收款", "二维码", "身份证", "证件", "病例", "病历", "报告", "账单", "聊天", "隐私", "私密", "密码", "备份",
      "发票", "合同", "护照", "银行卡", "签名", "扫码", "screenshot", "screen shot", "screen capture", "cleanshot",
      "screen recording", "password", "invoice", "billing", "identity", "private", "passport", "receipt",
      "personal id", "secret", "bank", "wallet", "qr-code", "qrcode", "qr_code", "wechat", "whatsapp", "微信",
      "支付宝", "simulator screen",
    ]
    return !privateWords.contains(where: { name.localizedCaseInsensitiveContains($0) })
  }
  /// The whole candidate set is visible in the local review. No writes and no scanning past moves.
  static func preview(_ org: Organizer, selected: [MoveItem], prior: [AlbumRef] = []) -> Self {
    guard let desktop = try? org.rootID(), selected.count <= 2000 else { return .empty }
    let fresh = read(org, desktop: desktop, items: selected, log: nil, approved: nil)
    if prior.isEmpty || fresh.refs.count == 5 { return fresh }
    let old = load(org, approved: prior)
    var photos = fresh.photos
    var refs = fresh.refs
    for index in old.refs.indices where photos.count < 5 && !photos.contains(old.photos[index]) {
      photos.append(old.photos[index])
      refs.append(old.refs[index])
    }
    return Self(photos: photos, refs: refs)
  }
  /// Re-read by identity so images edited, replaced, newly added or skipped after preview cannot appear.
  static func load(_ org: Organizer, approved: [AlbumRef]) -> Self {
    guard (1...5).contains(approved.count), let log = try? org.saved(), log.directories.count == org.specs.count
    else { return .empty }
    return read(org, desktop: log.desktop, items: log.moved, log: log, approved: approved)
  }
  private static func read(
    _ org: Organizer, desktop: EntryStamp, items: [MoveItem], log: MoveLog?, approved: [AlbumRef]?
  ) -> Self {
    let root = open(org.desktop.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW)
    guard root >= 0 else { return .empty }
    defer { close(root) }
    func match(_ fd: Int32, _ id: EntryStamp) -> Bool {
      var statbuf = stat()
      guard fstat(fd, &statbuf) == 0, Int64(statbuf.st_dev) == id.device, UInt64(statbuf.st_ino) == id.node
      else { return false }
      if let date = id.folderBirth {
        return date == [statbuf.st_birthtimespec.tv_sec, statbuf.st_birthtimespec.tv_nsec]
      }
      return true
    }
    guard match(root, desktop) else { return .empty }
    struct Candidate {
      let ref: AlbumRef
      let item: MoveItem
      let score: Int
    }
    var candidates = [Candidate]()
    var inspected = 0
    func consider(_ url: URL, item: MoveItem) {
      let n = url.lastPathComponent
      guard Self.formats.contains(url.pathExtension.lowercased()), Self.permitted(n),
        let stamp = org.candidate(url), !stamp.isFolder, stamp.bytes <= 24 * 1024 * 1024,
        stamp.bytes > 0, item.isFolder || stamp == item.stamp
      else { return }
      let ref = AlbumRef(source: item.stamp, child: item.isFolder ? n : nil, image: stamp)
      if let approved, !approved.contains(where: { $0.address == ref }) { return }
      let original = ["img_", "dsc", "dji_", "作品", "风景", "成片", "render", "final", "camera", "photo", "lr_"]
        .contains { n.localizedCaseInsensitiveContains($0) }
      let score = (original ? 4 : 0) + (item.isFolder ? 0 : 1) + (stamp.bytes > 200_000 ? 1 : 0)
      candidates.append(Candidate(ref: ref, item: item, score: score))
    }
    let ordered = items.reversed().filter { Self.permitted($0.name) && org.specs.indices.contains($0.bin) }
    for item in ordered {
      if let approved, !approved.contains(where: { $0.source == item.stamp }) { continue }
      let container = log == nil ? org.desktop : org.folders[item.bin]
      let source = container.appendingPathComponent(item.name)
      guard item.stamp.matches(source) else { continue }
      if !item.isFolder {
        consider(source, item: item)
        continue
      }
      guard org.candidate(source) == item.stamp else { continue }
      if let approved {
        for entry in approved where entry.source == item.stamp {
          if let n = entry.child, Self.permitted(n) { consider(source.appendingPathComponent(n), item: item) }
        }
      } else if inspected < 600 {
        guard
          let listing = org.fm.enumerator(
            at: source, includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles, .skipsPackageDescendants, .skipsSubdirectoryDescendants])
        else { continue }
        var perFolder = 0
        while inspected < 600, perFolder < 120, let url = listing.nextObject() as? URL {
          inspected += 1
          perFolder += 1
          guard url.deletingLastPathComponent().standardizedFileURL.path == source.standardizedFileURL.path
          else { continue }
          consider(url, item: item)
        }
      }
    }
    candidates.sort { a, b in
      if let approved {
        return (approved.firstIndex(where: { $0.address == a.ref }) ?? 6)
          < (approved.firstIndex(where: { $0.address == b.ref }) ?? 6)
      }
      if a.score != b.score { return a.score > b.score }
      if a.ref.image.seconds != b.ref.image.seconds { return a.ref.image.seconds > b.ref.image.seconds }
      return a.ref.image.node < b.ref.image.node
    }
    func decode(_ c: Candidate) -> (Data, AlbumRef)? {
      let bin = log.map { openat(root, $0.names[c.item.bin], O_RDONLY | O_DIRECTORY | O_NOFOLLOW) } ?? root
      guard bin >= 0 else { return nil }
      defer { if bin != root { close(bin) } }
      if let log, !match(bin, log.directories[c.item.bin]) { return nil }
      var parent = bin
      if c.item.isFolder {
        parent = openat(bin, c.item.name, O_RDONLY | O_DIRECTORY | O_NOFOLLOW)
        guard parent >= 0 else { return nil }
      }
      defer { if parent != bin { close(parent) } }
      guard !c.item.isFolder || match(parent, c.item.stamp) else { return nil }
      let fd = openat(parent, c.ref.child ?? c.item.name, O_RDONLY | O_NONBLOCK | O_NOFOLLOW)
      guard fd >= 0 else { return nil }
      let file = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
      defer { try? file.close() }
      let stamp = c.ref.image
      func valid() -> Bool {
        var info = stat()
        return match(fd, stamp) && fstat(fd, &info) == 0 && info.st_mode & S_IFMT == S_IFREG
          && info.st_nlink == 1 && info.st_flags & UInt32(SF_DATALESS | UF_HIDDEN) == 0
          && Int64(info.st_size) == stamp.bytes && info.st_mtimespec.tv_sec == stamp.seconds
          && info.st_mtimespec.tv_nsec == stamp.fraction
      }
      guard valid(), let data = try? file.read(upToCount: Int(stamp.bytes)), data.count == Int(stamp.bytes),
        valid(),
        let source = CGImageSourceCreateWithData(data as CFData, nil), CGImageSourceGetCount(source) == 1,
        let format = CGImageSourceGetType(source) as String?,
        [
          "public.jpeg", "public.png", "public.heic", "public.heif", "org.webmproject.webp", "public.tiff",
          "public.avif",
        ].contains(format),
        let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
        let w = props[kCGImagePropertyPixelWidth] as? Int, let h = props[kCGImagePropertyPixelHeight] as? Int,
        (320...16000).contains(min(w, h)), max(w, h) <= 16000, w * h <= 60_000_000, max(w, h) <= min(w, h) * 3
      else { return nil }
      var ref = c.ref
      ref.digest = Data(SHA256.hash(data: data))
      if let approved, !approved.contains(ref) { return nil }
      guard let thumbnail = try? Importer.decode(source) else { return nil }
      return (thumbnail, ref)
    }
    var refs = [AlbumRef]()
    var photos = [Data]()
    for c in candidates.prefix(24) {
      if refs.count == 5 { break }
      if let (data, ref) = autoreleasepool(invoking: { decode(c) }), !photos.contains(data) {
        refs.append(ref)
        photos.append(data)
      }
    }
    return Self(photos: photos, refs: refs)
  }
}

extension Mountain {
  var approvedPhotos: [AlbumRef] {
    guard prefs.bool(forKey: "albumOptIn"), let data = prefs.data(forKey: "albumIndex"),
      let approved = try? JSONDecoder().decode([AlbumRef].self, from: data), approved.count <= 5
    else { return [] }
    return approved
  }
  func populateAlbum(_ engine: Organizer, selection: [AlbumRef]? = nil) async {
    albumRequest += 1
    let ticket = albumRequest
    albumUnavailable = 0
    let approved = selection ?? approvedPhotos
    if let selection {
      // Never retain an earlier, wider selection if the new confirmation was narrower.
      prefs.set(!selection.isEmpty, forKey: "albumOptIn")
      prefs.removeObject(forKey: "albumIndex")
      picture.setLibrary([])
    }
    guard !approved.isEmpty else {
      if ready {
        applyLayout()
        updateMenu()
      }
      return
    }
    let result = await Task.detached(priority: .utility) { LocalAlbum.load(engine, approved: approved) }.value
    guard ticket == albumRequest, prefs.bool(forKey: "albumOptIn"), !restoreOnOpen, folderState != "restoring"
    else { return }
    albumUnavailable = max(0, approved.count - result.refs.count)
    if selection != nil || albumUnavailable > 0 {
      prefs.set(try? JSONEncoder().encode(result.refs), forKey: "albumIndex")
    }
    guard desktop.onTarget, plan.stages.contains(.widgets) else { return }
    picture.setLibrary(result.photos)
    if ready {
      applyLayout()
      updateMenu()
    }
  }

  func hideDesktopPhotos() {
    albumRequest += 1
    albumUnavailable = 0
    prefs.set(false, forKey: "albumOptIn")
    prefs.removeObject(forKey: "albumIndex")
    picture.setLibrary([])
    applyLayout()
    updateMenu()
  }
}
