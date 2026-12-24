# 换一台 Mac 验证 · Cross-Mac test

在测试机上用[提示词](PROMPTS.zh-CN.md)里的「想先选一选」测试三档。明确说「阿方同款」应直接走原版。选你日常用的、能操作这台 Mac 的 Agent。优先找从没装过 Xcode 或命令行开发工具的 Mac，也欢迎 Intel、不同缩放和多显示器。不要为了测试卸载已有工具。

## 一台机器试一条就有用

每档先看配置预算。完整同款直接使用山景。另两档可沿用当前壁纸、从本机选图或使用山景。各档默认在当前普通桌面保留已有组件。只选创作档位和必要的壁纸。真实文件移动与壁纸更改需要本人核对本机清单。

| 路线 | 观察点 |
|---|---|
| 阿方同款 | 检查山景、太阳、侧边原版卡片和 3～5 个分类。拖入无隐私的文字或文稿，试试提词器。 |
| 改造 · 保留壁纸 | 请 Agent 把日历改成海绿月亮，再把愿望卡换到另一侧。单独改外观时只保留一个预览。试试翻月、加一、撤销和「切回上次的外观与排版」，刚记录的心愿应保留。 |
| 改造 · 山景 | 确认分类按数量居中，图案与山景风格一致。用自己选的本机照片改一张卡，试试还原。 |
| 自由创作 | 实际用一次，看它能帮你解决什么，确认自己知道如何关闭或撤销。没有指定模板、技术、目标或结尾。只装了默认组件不能算完成。 |

### 单独验证自由创作

用虚构的习惯做测试。例如「我下班才想起给家里打电话，那时常常太晚了」。看 Agent 是否从已知信息出发，做出了能用的交互。空白会话也试一次，确认没有编造往事或要求粘贴聊天记录。只要小组件时，原有文件和壁纸应保持不变。单独点名第三章「藏彩蛋」时，仍按视频里的时钟和结尾处理。

[打给家里](../Example/CallHome.html)可下载后离线打开。点按钮应看见两地都合适的时间，再点一次应回到当前时间。[单卡配置](AUTHORING.md)只用于验证选用现成 App 的情况。下面的检查按实际启用的功能进行。

### 先验证真正的桌面

1. 在单独测试账户放几份没有隐私和引用关系的文件、一个带子目录的旧工程、一个有照片的原文件夹。试用 3 类写作、5 类摄影或本机自动分类。先取消一次，核对文件和壁纸未变，再重新激活或重新配置。请勿拿重要工程或同步中的文件试验。
2. 核对本机清单、自定义去向和预计剩余数，只勾选样本。确认后用访达「显示简介」核对真实目录，检查原文件夹内部结构和散文件的去向。全部可移动时应只留 3～5 个分类。另放一个未下载文件或取消勾选一项，应用应报告还有遗留。拒绝访达权限时应停止移动。不要改全局设置。
3. 确认相册默认关闭。打开预览，确认新图未勾选，点一张和整理一起确认。只应出现选过的样本照。退出后换入一张同名测试图，再开应跳过并显示数量，新增的照片也不应出现。看空位有没有被其他合适工具接替。往旧工程里加一份样本，选「还原原桌面并退出…」，新内容应随旧工程归位。另试直接往新分类加文件、编辑散文件或在桌面新建同名项目，检查保留提示。自己换过的壁纸不应被覆盖。
4. 在另一台 Mac 测试时，截图请自行打码。只反馈版本、屏幕大小、文件数量、实际行为和必要错误信息。

### 已有小组件的测试

- `fd inspect` 只读可见窗口位置。默认在这里融合。允许查看截图与允许移动原件相互独立。拒绝截图后仍能按位置避让。已有日历且用途已知时跳过重复卡片。核对时间居中、`layout.overlapCount=0`，确认原生组件仍可点击。
- 只在主动请求时选择重新排版或新建普通桌面。重排先看编号方案。切到其他桌面，卡片应报告 `away` 且不显示，切回后恢复。原生组件可能跨桌面显示，桌面文件夹在各空间共享。空间不足时核对 `attention` 和具体原因。测试无需删除原件。

### 已有验证边界

0.9 用本机 AppKit、WebKit、公开样片和独立测试目录验证了从短配置生成信件、点纸飞机拆信、收好信件、切换班次、行李清单跨天重置和模拟避让。另测了 1280×720 到 2560×1440 的构图、前景轮廓、点击范围、窗口隐藏与恢复。截图是渲染结果，访达文件夹是尺寸和位置示意。真实窗口点击穿透、其他电脑的首次运行和系统壁纸切换还需要独立验证。

- 试试让 Agent 用 [纸飞机示例](../Example/PaperPlane.json)做一份新配置。纸飞机要跟信封联动。壁纸不适合时允许换图案，核对 `skyAdjusted` 和实际动作。
- 验证 `artwork.mode=independent` 的时候，试点亮处，再点旁边的空白处。前者应该触发动作，后者应该交还访达。保留一块已有系统小组件，检查它仍可点击。
- 使用普通静态壁纸时，手动换到不同的图片文件。等约十秒，检查时钟是否居中，亮点能否重新避让。切换 Space 后检查原布局。相同文件内的动态变化另记。
- 相册仍默认不展示。测试信请使用虚构内容。提交反馈时不附私人图片、路径、坐标或聊天记录。

0.8 用临时目录中的文件和嵌套文件夹验证分类、重名保护、旧记录接续、相册筛选和撤销。主流程使用模拟访达和壁纸接口，示例图为 App 绘制。真实桌面能否仅剩目标分类，仍需在另一台 Mac 按上述步骤确认。

0.7 开发时，在一台 Apple 芯片 Mac 的 macOS 27.2.1 主屏上，经许可只用四份自建样本和四个测试目录。访达按目标坐标放置了四个目录，四个自定义图标均有实际数据。撤销后四份样本的文件身份、内容和坐标一致，测试项已收回，其他可见图标与原生组件的边界未改变。随后补充了适配图标尺寸、标签方向和拥挤环境的规则。新版几何分支用模拟屏幕验证。

在同一主屏短暂切换静态壁纸一次，回读原图位置、内容、缩放与裁切一致。初次填充色浮点值未逐位相等。改用系统校准色彩空间后通过离线往返，未再改动真实壁纸。新机首次打开、真实权限弹窗、动态壁纸、iCloud 同步过程、Intel 真机及多屏仍待独立验证。原生日历点击和切换空间在 0.6 开发期间验证过，不能视作 0.7 的新机验收。

### 功能测试

1. 首次整理应先核对本机清单。之后单独要求改外观时，检查预览保留与还原。
2. 选保留壁纸时，注意是否用上了启动时的画面。使用目标桌面当前的系统壁纸。读取不到时保留原样。检查时间的冒号是否在主屏中线。1470 × 956 逻辑点屏幕的中线是 x=735。换一侧放 Dock、拖动时钟、进专注再返回，时间应保持居中。若有多个候选，让 Agent 试一次「保留功能，换一个更安静的元素」，然后取消试试。检查卡片、任务和心愿没有丢失。
3. 从「这一小时」或专注任务点进当天日历。可自由拒绝权限后试手填。若自愿允许完全访问，请用无隐私样本验证较早、全天、重复标题的活动和空白日。修改任务不重开计时。不要公开日程。
4. 右键选 5 分钟。试暂停、暂看桌面、返回和「结束专注」的二次确认。提前结束应跳过结尾。另一次自然走完应直接看到 2027 和四个词，约十秒后恢复。菜单预演不能代替实测。
5. 另可单独验证三个章节能否接续。测试机没有相关记忆时应使用通用起步方案。预览取消应保留旧方案。如自愿从 0.2 到 0.6 带入心愿，核对次数和新关键词。不要公开自己的名称或文件。

## 系统弹窗和反馈

系统可能阻止未公证的测试版首次启动。按 [Apple 官方说明](https://support.apple.com/zh-cn/102445)自行判断。不要绕过防护。若受阻，记录停在哪一步即可。日历可拒绝，其他系统权限也由本人处理。

## 反馈只写必要信息

可在 [Issues](https://github.com/AFangTeam/FangDesk2027/issues) 自行反馈。不要公开壁纸、文件名、配置、个人寄语、项目数据或完整日志。

```text
macOS 版本，芯片，桌面缩放，显示器数量
Agent 名称，是否已有开发工具
选的路线和壁纸，是否预览文件
下载校验，首次打开，点击效果，重启保留，退出还原
实际问题，预期结果，最少复现步骤
选填：Agent 显示的实际 Token 用量，是否包含排错或接项目
```

## Agent verification and recovery

Use the [setup guide](AGENT_START.md). Confirm the uploader, release tag, archive checksum and macOS prompts. `install` does not launch the app. `start` requests a normal launch. `status` checks the live PID, profile, version and receipt age (≤35 seconds). Check for the requested chapters, `annualVisible`, `elementVisible`, expected `visibleCards`, `failedCards`, `noRoom` and `omitted`. A visual check and real click are still needed.

- `choose-desktop` needs an ordinary Space. `rearrange` waits for the prior proposal and manual adjustment. `away` means switch back there. `preview` waits for the viewer. Inspect `workspace`, `folderShortcuts`, `styledWidgets` and `themeState`. A nonzero status exit is intentional until fully ready. `loading` is temporary. `review` means a local decision is pending. `attention` requires a closer look. `stopped` or a stale report never proves a running app. `visualReady` is tracked separately from file work.
- `folderState` can be `off`, `review`, `applying`, `deferred`, `positioned`, `partial`, `attention`, `cancelled`, `restoring` or `restored`. Require `desktopReady=true`, `layout.fullScreenDesktopLayer=false` and, for folders, `positioned`, `folderShortcuts=0`, 3–5 real folders with `folderCount=targetFolders`, `onlyCategories=true`, `remaining=0`, `remainingFolders=0`, `otherIcons=0`, verified icon and position fields, and no skipped selections. Compare `groupedFolders`, `recorded`, `albumSource`, `albumCount`, `albumUnavailable`, `albumVisible` and `supplements` with the local result. Check `nativeDesktop.wallpaper`. Do not treat `preserved`, `changed`, `review` or `analysis=fallback` as a matched system image. Folder names and file paths stay out of the status packet.
- For `surprise`, check `clockCentered` and compare `clockCenterX` with `screenCenterX` (tolerance 0.5 pt). The current `motif` must be listed in `skyChoices`. Test `fd sky auto` in a live preview. A request outside the list should fail without changing the theme. [Visual rules](SKY.md)
- The app lives at `~/Applications/FangDesk 0.9.app`. Local files live under `~/Library/Application Support/FangDesk/Series7/`. Profiles use separate UUIDs. `Current` selects one profile. `Ports` and the file journal are shared within this series. Card state, settings and notes also use macOS preferences. The journal contains local filenames. Keep it private and available for recovery.
- Ordinary quit leaves Finder changes in place. For a requested undo from the original desktop, `/bin/zsh -f scripts/setup.zsh restore` opens the local confirmation. This works even after quitting. Unchanged loose files and the original folders with their current contents are returned. Additions directly inside a category or collisions stay put. Folder names, paths and original image backups are private. Keep the recovery data. Do not remove a profile, folder or journal to undo changes.
- To switch the active profile only, quit from the menu, run `/bin/zsh -f scripts/setup.zsh activate PREVIOUS_UUID` and start again. 0.9 keeps 0.7 and 0.8 profiles and recovery records in Series7. Do not run both builds together. After 0.8 updates a journal, continue restoring with 0.8. To change existing physical categories, first complete recovery. After `fresh` the optional viewer-approved `retain-goals 0.6 DRAFT` (or 0.2–0.5) copies wishes and progress only. For 0.2 through 0.6, use that older series for its own moves.

## Maintainer verification

In a logged-in macOS development environment run `./Tests/run.zsh`. This compiles test code and briefly displays application panels. It uses synthetic file trees, local sample photos, isolated profiles and a one-shot example project. The test build skips Finder placement on the real desktop. The application checks run with the compiler search paths disabled. Calendar checks use fixtures. Test the actual Apple Events and Calendar permission flows on a separate test account. This suite cannot prove that an independent Mac can open the downloaded build.

For a release, start from a clean commit and run `./build.sh release` with Xcode installed on the maintainer machine. Verify both architectures, code signature integrity, the embedded revision, resources and checksums before publishing. Keep the archive and SHA-256 file matched to that tag. Check a public anonymous download separately. Do not replace an existing release.
