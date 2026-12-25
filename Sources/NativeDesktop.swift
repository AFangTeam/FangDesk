import AppKit

extension Mountain {
  var pictureChange: PictureChange { PictureChange(storage: FD.home, system: .main) }
  var folderEngine: Organizer? {
    guard let desk = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first else {
      return nil
    }
    // A later profile can restore an older journal without guessing its category names.
    let specs = plan.folders ?? [L10n.text("影音创作"), L10n.text("项目文件"), L10n.text("灵感图片"), L10n.text("文档资料")].map { FolderSpec(name: $0) }
    return Organizer(
      desktop: desk, storage: FD.home, specs: specs, adaptive: plan.autoFolders == true,
      categoryNames: plan.categoryNames ?? [:])
  }
  var hasRecovery: Bool {
    (folderEngine.map { Organizer.exists($0.ledger) } ?? false) || Organizer.exists(pictureChange.ledger)
  }
  var pictureDescription: String {
    switch plan.wallpaper {
    case .keep: return L10n.text("保留当前系统壁纸和原生组件。")
    case .image: return L10n.text("备份当前静态壁纸后换成你选的图片，保留原生组件。")
    case .mountain: return L10n.text("备份当前静态壁纸后换成阿方山景，保留原生组件。")
    }
  }

  func configureFolderReview() {
    folderState = plan.folders == nil ? "off" : "review"
    nativeState.wallpaper = plan.wallpaper == .keep ? "kept" : "review"
    #if FD_TEST
      // No Finder access or system writes in this build. Tests inject measured results explicitly.
      if plan.version == 1 { nativeState.wallpaper = "kept" }
    #else
      if restoreOnOpen {
        folderState = "review"
        DispatchQueue.main.async { [weak self] in self?.reverseDesktop() }
        return
      }
      if plan.version == 1 {
        nativeState.wallpaper = "kept"
        return
      }
      let activated = prefs.bool(forKey: "nativeAccepted8")
      let extending =
        Organizer.exists(FD.directory.appendingPathComponent("BasedOn"))
        && !Organizer.exists(FD.directory.appendingPathComponent("ReviewFolders"))
      let hasFolders = folderEngine.map { Organizer.exists($0.ledger) } ?? false
      let pictureMatches = plan.wallpaper == .keep || desktop.source.map(pictureChange.matches) == true
      let priorReview = hasFolders && (try? folderEngine?.resolved().saved()?.schema) == 3
      if activated || (extending && pictureMatches && (plan.folders == nil || (hasFolders && priorReview))) {
        nativeState.wallpaper = pictureMatches ? (plan.wallpaper == .keep ? "kept" : "applied") : "changed"
        if !pictureMatches { plan.wallpaper = .keep }
        if hasFolders {
          do {
            guard let engine = try folderEngine?.resolved(), let log = try engine.saved() else {
              throw SetupIssue(L10n.text("无法核对原整理记录。"))
            }
            if plan.folders != nil { plan.folders = engine.specs }
            nativeState.expectedFolders = log.names.count
            finderNames = log.names
            nativeState.realFolders = log.directories.count
            nativeState.recorded = log.moved.count
            nativeState.groupedFolders = log.moved.filter(\.isFolder).count
            try countDesktop(engine)
            if plan.stages.contains(.widgets), plan.requestsAlbum, prefs.bool(forKey: "albumOptIn"),
              !(policy.omit ?? []).contains("photo")
            {
              loadingAlbum = true
              Task { @MainActor [weak self] in
                guard let self else { return }
                await self.populateAlbum(engine)
                self.loadingAlbum = false
                self.report()
              }
            }
            nativeState.icons = engine.folders.allSatisfy { $0.hasCustomIcon }
            let map = FinderDesktop.query(log.names)
            adoptFinder(map)
            verifyFolderPositions()
          } catch {
            folderState = "attention"
            folderDetail = "check-existing-folders"
          }
        } else if plan.folders != nil {
          folderState = "deferred"
        }
        prefs.set(true, forKey: "nativeAccepted8")
        refreshComposition(reset: true)
        return
      }
      if plan.folders != nil && plan.organize == .review {
        DispatchQueue.main.async { [weak self] in self?.reviewDesktop() }
      } else if plan.wallpaper != .keep {
        folderState = plan.folders == nil ? "off" : "deferred"
        DispatchQueue.main.async { [weak self] in self?.confirmPictureOnly() }
      } else {
        folderState = plan.folders == nil ? "off" : "deferred"
        prefs.set(true, forKey: "nativeAccepted8")
      }
    #endif
  }

  func notifyFolders(_ message: String, detail: String, entries: [String] = []) {
    let alert = NSAlert()
    alert.messageText = message
    alert.informativeText = detail
    addLocalDetails(entries, to: alert)
    alert.runModal()
  }
  func addLocalDetails(_ entries: [String], to alert: NSAlert) {
    if !entries.isEmpty {
      // File names are only ever shown in this local view, never the agent's status receipt.
      let scroll = NSScrollView(frame: Box(x: 0, y: 0, width: 460, height: 172))
      scroll.hasVerticalScroller = true
      scroll.borderType = .bezelBorder
      let list = NSTextView(frame: Box(origin: .zero, size: scroll.contentSize))
      list.isEditable = false
      list.isVerticallyResizable = true
      list.autoresizingMask = [.width]
      list.font = .systemFont(ofSize: 13)
      list.textContainerInset = CGSize(width: 6, height: 7)
      list.string = entries.joined(separator: "\n")
      scroll.documentView = list
      alert.accessoryView = scroll
    }
  }
  func folderError(_ error: Error, reason: String = "check-local-dialog") {
    applyingDesktop = false
    folderState = "attention"
    folderDetail = reason
    if nativeState.wallpaper == "review" { nativeState.wallpaper = "preserved" }
    updateMenu()
    report()
    let hint = hasRecovery ? L10n.text(" 已记录的整理操作可从菜单栏还原。") : L10n.text(" 可从菜单栏重新核对文件。")
    notifyFolders(L10n.text("请核对桌面"), detail: error.localizedDescription + hint)
  }
  func cancelDesktopReview() {
    applyingDesktop = false
    if prefs.bool(forKey: "nativeAccepted8") {
      folderState = nativeState.placed ? "positioned" : plan.folders == nil ? "off" : "deferred"
      report()
      return
    }
    folderState = "cancelled"
    report()
    do { try FD.active?.revertPointer() } catch {
      folderError(error)
      return
    }
    NSApp.terminate(nil)
  }
  func confirmPictureOnly() {
    guard desktop.onTarget, !applyingDesktop else { return }
    let d = NSAlert()
    d.messageText = L10n.text("更新当前桌面的系统壁纸？")
    d.informativeText = pictureDescription + L10n.text(" 退出后保留。菜单栏可还原原桌面。")
    d.addButton(withTitle: L10n.text("应用壁纸"))
    d.addButton(withTitle: L10n.text("取消"))
    NSApp.activate(ignoringOtherApps: true)
    guard d.runModal() == .alertFirstButtonReturn, desktop.onTarget else {
      cancelDesktopReview()
      return
    }
    applySystemPicture()
    prefs.set(true, forKey: "nativeAccepted8")
    updateMenu()
    report()
  }

  func applySystemPicture() {
    guard plan.wallpaper != .keep else {
      nativeState.wallpaper = "kept"
      return
    }
    do {
      guard desktop.onTarget, let source = desktop.source else { throw SetupIssue(L10n.text("请回到原来的主桌面。")) }
      try pictureChange.apply(source)
      nativeState.wallpaper = "applied"
    } catch {
      nativeState.wallpaper = "preserved"
      plan.wallpaper = .keep
      refreshComposition(reset: true)
      notifyFolders(L10n.text("系统未确认新壁纸"), detail: error.localizedDescription + L10n.text(" 没有用全屏窗口替代壁纸。可以继续整理文件。"))
    }
  }

  func reviewDesktop() {
    guard !applyingDesktop, desktop.onTarget, let candidate = folderEngine, plan.folders != nil,
      folderReview == nil, previewPanel == nil
    else { return }
    do {
      let engine = try candidate.resolved()
      let list = try engine.preview()
      let icons = engine.specs.indices.map {
        FolderArt.make($0, folder: engine.specs[$0], theme: DeskTheme.current)
      }
      let dialog = FolderReview(list: list, spec: engine.specs, icons: icons)
      let foldersFirst = plan.stages == [.folders]
      dialog.offerAlbum =
        !Set(policy.omit ?? []).contains("photo")
        && (foldersFirst || (plan.stages.contains(.widgets) && plan.requestsAlbum))
      dialog.previewEngine = engine
      dialog.previouslyApproved = approvedPhotos
      dialog.albumPrompt = foldersFirst ? L10n.text("为之后的桌面相册挑选照片 · 本次勾选项及原文件夹第一层") : L10n.text("预览并勾选我的作品 · 本次勾选项及原文件夹第一层，最多 5 张")
      if !dialog.previouslyApproved.isEmpty { dialog.albumPrompt = L10n.text("重新选作品 · 最多 5 张，不打开预览则沿用上次选择") }
      folderReview = dialog
      folderState = "review"
      report()
      let selected = dialog.confirm(wallpaper: pictureDescription)
      folderReview = nil
      guard let selected, desktop.onTarget else {
        cancelDesktopReview()
        return
      }
      guard selected.count <= 2000 else { throw SetupIssue(L10n.text("一次最多整理 2000 项，请减少勾选数量。")) }
      applyingDesktop = true
      folderState = "applying"
      nativeState.expectedFolders = engine.specs.count
      nativeState.selected = selected.count
      nativeState.moved = 0
      nativeState.excluded = list.excluded
      report()
      updateMenu()
      let approved = dialog.approved
      let points = FinderDesktop.snapshot(selected)
      guard let points, points.count == selected.count else {
        folderError(
          SetupIssue(L10n.text("无法记录原图标位置。本次未移动文件或更换壁纸。请核对访达自动化权限、桌面显示与叠放设置。")),
          reason: "finder-access-or-positions")
        return
      }
      guard desktop.onTarget else { throw SetupIssue(L10n.text("已切换桌面，请在原桌面继续。")) }
      applySystemPicture()
      guard desktop.onTarget else { throw SetupIssue(L10n.text("已切换桌面，请在原桌面继续。")) }
      Task { @MainActor [weak self] in
        guard let self else { return }
        do {
          let moved = try await Task.detached {
            try engine.apply(selected, positions: points)
          }.value
          self.nativeState.moved = moved
          if dialog.offerAlbum {
            await self.populateAlbum(engine, selection: approved)
          }
          self.prefs.set(true, forKey: "nativeAccepted8")
          try self.placeFolders(engine, reviewed: list.files, selected: selected)
        } catch { self.folderError(error) }
      }
    } catch { folderError(error) }
  }

  func adoptFinder(_ map: FinderFrames) {
    desktop.finder = map
    measureDesktop()
    others = obstacles
    refreshComposition(reset: true)
  }

  func countDesktop(_ engine: Organizer) throws {
    let left = try engine.remaining()
    nativeState.remaining = left.count
    nativeState.remainingFolders = left.filter { EntryStamp($0, directory: true) != nil }.count
  }

  func verifyFolderPositions() {
    nativeState.extraIcons = desktop.finder.measured ? desktop.finder.other.count : -1
    nativeState.placed = desktop.finder.accepts(finderNames, at: desktop.shelfAnchors)
    let complete = nativeState.complete
    folderState = complete ? "positioned" : "partial"
    folderDetail =
      complete
      ? "finder-verified" : nativeState.onlyCategories ? "check-counts-and-finder" : "desktop-items-remain"
  }

  func placeFolders(_ engine: Organizer, reviewed: [MoveItem] = [], selected: [MoveItem] = []) throws {
    guard let log = try engine.saved(), log.directories.count == engine.specs.count else {
      throw SetupIssue(L10n.text("原目录不完整，请从菜单栏核对整理记录。"))
    }
    nativeState.realFolders = log.directories.count
    plan.folders = engine.specs
    nativeState.expectedFolders = engine.specs.count
    nativeState.recorded = log.moved.count
    nativeState.groupedFolders = log.moved.filter(\.isFolder).count
    try countDesktop(engine)
    finderNames = log.names
    guard desktop.onTarget else { throw SetupIssue(L10n.text("文件已整理，请回到原桌面再排列。")) }
    let map = FinderDesktop.settled(log.names)
    adoptFinder(map)
    var good = true
    for (i, url) in engine.folders.enumerated() {
      try engine.validate(log)
      let icon = FolderArt.make(i, folder: engine.specs[i], theme: DeskTheme.current)
      if !NSWorkspace.shared.setIcon(icon, forFile: url.path, options: []) || !url.hasCustomIcon {
        good = false
      }
    }
    nativeState.icons = good
    let targets = desktop.shelfAnchors
    if map.measured, !map.metrics.automatic, targets.count == log.names.count, desktop.onTarget {
      try engine.validate(log)
      adoptFinder(FinderDesktop.query(log.names, movingTo: targets))
    }
    applyingDesktop = false
    verifyFolderPositions()
    updateMenu()
    report()
    if folderState != "positioned" {
      var note = L10n.text("已移入 %1$@ 项，跳过 %2$@ 项。", String(describing: nativeState.moved), String(describing: max(0,nativeState.selected-nativeState.moved)))
      if nativeState.remaining > 0 {
        note += L10n.text(" 桌面另留 %1$@ 项，含 %2$@ 个目录。未选、占用或受保护的项目未移动。", String(describing: nativeState.remaining), String(describing: nativeState.remainingFolders))
      } else if nativeState.extraIcons > 0 {
        note += L10n.text(" 访达仍显示 %1$@ 个其他图标，可能包含磁盘。", String(describing: nativeState.extraIcons))
      }
      if !nativeState.icons { note += L10n.text(" 有文件夹图标未能核实。") }
      if !nativeState.placed { note += L10n.text(" 未能核实中下方位置。请检查访达权限、叠放或自动排序。不会代改系统设置。") }
      let entries = (try? engine.leftovers(reviewed: reviewed, selected: selected)) ?? []
      notifyFolders(L10n.text("文件夹已建立，部分结果需核对"), detail: note + L10n.text(" 菜单栏可重新整理或还原。"), entries: entries)
    }
  }

  func refreshFolders() {
    guard !applyingDesktop, desktop.onTarget else { return }
    do {
      guard let engine = try folderEngine?.resolved() else { return }
      applyingDesktop = true
      try placeFolders(engine)
    } catch { folderError(error) }
  }

  func refreshFinderFramesIfNeeded() {
    #if !FD_TEST
      guard ready, desktop.onTarget, !applyingDesktop, desktop.finder.measured, !finderNames.isEmpty,
        previewPanel == nil, folderReview == nil
      else { return }
      let map = FinderDesktop.query(finderNames)
      let prior = nativeState.remaining
      let previousFolders = nativeState.remainingFolders
      do {
        guard let engine = try folderEngine?.resolved() else { throw SetupIssue(L10n.text("整理记录不可用。")) }
        try countDesktop(engine)
      } catch {
        nativeState.remaining = -1
        nativeState.remainingFolders = -1
      }
      guard
        map != desktop.finder || prior != nativeState.remaining
          || previousFolders != nativeState.remainingFolders
      else { return }
      if map.measured { adoptFinder(map) } else { desktop.finder.measured = false }
      verifyFolderPositions()
      updateMenu()
      report()
    #endif
  }

  func reverseDesktop() {
    guard !applyingDesktop, desktop.onTarget, folderReview == nil, previewPanel == nil else { return }
    guard hasRecovery else {
      notifyFolders(L10n.text("没有可还原的记录"), detail: L10n.text("没有找到本版的文件或壁纸改动。"))
      if restoreOnOpen { NSApp.terminate(nil) }
      return
    }
    let dialog = NSAlert()
    dialog.messageText = L10n.text("还原原桌面并退出 FangDesk？")
    dialog.informativeText =
      L10n.text("移回未变动的文件。原文件夹会带着现在的全部内容一起归位，尽量还原图标位置。只收回本软件创建的空目录。桌面有同名文件时两边都保留。单独改过的文件和直接放进分类的新内容留在原处。壁纸若已被你更换，将保留新选择。")
    dialog.addButton(withTitle: L10n.text("取消"))
    dialog.addButton(withTitle: L10n.text("还原原桌面"))
    if let raw = folderEngine, Organizer.exists(raw.ledger) {
      do {
        let entries = try raw.resolved().recoveryPreview()
        addLocalDetails(entries, to: dialog)
      } catch {
        notifyFolders(L10n.text("无法核对原整理记录"), detail: L10n.text("未开始还原。") + error.localizedDescription)
        if restoreOnOpen { NSApp.terminate(nil) }
        return
      }
    }
    NSApp.activate(ignoringOtherApps: true)
    guard dialog.runModal() == .alertSecondButtonReturn, desktop.onTarget else {
      if restoreOnOpen { NSApp.terminate(nil) }
      return
    }
    applyingDesktop = true
    folderState = "restoring"
    report()
    Task { @MainActor [weak self] in
      guard let self else { return }
      var notes = [String]()
      var details = [String]()
      var restored = 0
      if let raw = self.folderEngine, Organizer.exists(raw.ledger) {
        do {
          let engine = try raw.resolved()
          let result = try await Task.detached { try engine.undo() }.value
          restored = result.restored
          details = result.details
          if result.left + result.foldersLeft > 0 {
            notes.append(L10n.text("保留 %1$@ 个变化或重名文件、%2$@ 个含内容或无法核实的目录。", String(describing: result.left), String(describing: result.foldersLeft)))
          }
          if result.restored > 0 {
            let names = result.eligibleNames(on: engine.desktop)
            var matched = 0
            for isFolder in [false, true] {
              var batch = names.filter { result.identities[$0]?.isFolder == isFolder }
              while self.desktop.onTarget, !batch.isEmpty {
                let group = Array(batch.prefix(200))
                batch.removeFirst(group.count)
                let known = FinderDesktop.settled(group, folders: isFolder)
                guard known.measured, self.desktop.onTarget else { break }
                let safe = group.filter {
                  known.positions[$0] != nil
                    && result.identities[$0]?.matches(engine.desktop.appendingPathComponent($0)) == true
                }
                let points = safe.compactMap { result.originals[$0]?.point }
                let map =
                  known.metrics.automatic
                  ? known : FinderDesktop.query(safe, movingTo: points, folders: isFolder)
                matched += safe.filter { map.positions[$0] == result.originals[$0] }.count
              }
            }
            if matched < result.restored { notes.append(L10n.text("文件已回到桌面，有 %1$@ 项的原图标位置未能核对。", String(describing: result.restored - matched))) }
          }
        } catch { notes.append(error.localizedDescription) }
      }
      do {
        guard self.desktop.onTarget else { throw SetupIssue(L10n.text("请回到原桌面再还原壁纸。")) }
        if try self.pictureChange.restore() { self.nativeState.wallpaper = "restored" }
      } catch { notes.append(error.localizedDescription) }
      self.applyingDesktop = false
      if self.ready || FD.active != nil {
        self.prefs.set(false, forKey: "nativeAccepted8")
        self.albumRequest += 1
        self.albumUnavailable = 0
        self.prefs.set(false, forKey: "albumOptIn")
        self.prefs.removeObject(forKey: "albumIndex")
        self.picture.setLibrary([])
      }
      self.nativeState.recorded = max(0, self.nativeState.recorded - restored)
      if !self.hasRecovery {
        self.nativeState.realFolders = 0
        self.nativeState.placed = false
        self.nativeState.icons = false
      }
      self.folderState = notes.isEmpty ? "restored" : "partial"
      self.folderDetail = "restored \(restored), warnings \(notes.count)"
      self.report()
      if !notes.isEmpty {
        self.notifyFolders(L10n.text("已还原 %1$@ 项，部分内容需核对", String(describing: restored)), detail: notes.joined(separator: "\n"), entries: details)
      }
      NSApp.terminate(nil)
    }
  }
}

extension URL {
  var hasCustomIcon: Bool {
    // URL.customIconKey can return nil even after a successful Finder folder icon write.
    // Verify the custom-icon flag and the backing icon data without following a link.
    guard EntryStamp(self, directory: true) != nil else { return false }
    var info = [UInt8](repeating: 0, count: 32)
    guard getxattr(path, "com.apple.FinderInfo", &info, 32, 0, XATTR_NOFOLLOW) == 32,
      info[8] & 0x04 != 0
    else { return false }
    let icon = appendingPathComponent("Icon\r")
    return getxattr(icon.path, "com.apple.ResourceFork", nil, 0, 0, XATTR_NOFOLLOW) > 0
  }
}
