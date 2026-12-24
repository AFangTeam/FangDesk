# 换一台 Mac 验证 · Cross-Mac test

在测试机上复制[完整提示词](PROMPTS.zh-CN.md)的最后一句。选你日常用的、能操作这台 Mac 的 Agent。优先找从没装过 Xcode 或命令行开发工具的 Mac，也欢迎 Intel、不同缩放和多显示器。不要为了测试卸载已有工具。

## 一台机器试一条就有用

每档先看配置预算。完整同款直接使用山景。另两档可沿用当前壁纸、从本机选图或使用山景。各档默认在当前普通桌面保留已有组件。只选创作档位和必要的壁纸。真实文件移动与壁纸更改需要本人核对本机清单。

| 路线 | 观察点 |
|---|---|
| 阿方同款 | 检查山景、太阳、侧边原版卡片和四个分类。拖入无隐私的文字或文稿，试试提词器。 |
| 改造 · 保留壁纸 | 请 Agent 把日历改成海绿月亮，再把愿望卡换到另一侧。单独改外观时只保留一个预览。试试翻月、加一、撤销和「切回上次的外观与排版」，刚记录的心愿应保留。 |
| 改造 · 山景 | 确认分类沿用四个原图案。用自己选的本机照片改一张卡，试试还原。 |
| 自由创作 | 确认工具能解决一个真实问题。试一下实际点击，关掉 Agent，重开 App 查询状态。检查互动小物件、生活目标和四个关键词是否像你自己。 |

### 先验证真正的桌面

1. 在单独测试账户准备四份没有隐私和引用关系的样本，如视频、压缩包、图片和文档。原有目录和原生组件留在原位。首次点「取消」核对文件和壁纸未变。重新激活候选方案或重做配置。请勿拿重要工程、同步中的文件或公司资料做测试。
2. 再次打开，检查四个名称和去向。只勾选样本，可改一项去向。确认后在访达按「显示简介」核对实际目录和位置。跳过权限时应说明受限，不应伪造完成。不要改全局排列设置。试一次双击、拖入一份新样本，再正常退出。文件夹、内容和已应用的系统壁纸应保留。
3. 重新打开，选「还原原桌面并退出…」。未变动样本应回到桌面，空目录应被收回，放入新样本的目录应保留。检查静态原图是否恢复。另一轮可修改一份测试文件或在桌面新建同名样本，确认两边都在，例外在本机列明。若自己换过壁纸，不应覆盖你的选择。
4. 在另一台 Mac 测试时，截图请自行打码。只反馈版本、屏幕大小、文件数量、实际行为和必要错误信息。

### 已有小组件的测试

- `fd inspect` 只读可见窗口位置。默认在这里融合。允许查看截图与允许移动原件相互独立。拒绝截图后仍能按位置避让。已有日历且用途已知时跳过重复卡片。核对时间居中、`layout.overlapCount=0`，确认原生组件仍可点击。
- 只在主动请求时选择重新排版或新建普通桌面。重排先看编号方案。切到其他桌面，卡片应报告 `away` 且不显示，切回后恢复。原生组件可能跨桌面显示，桌面文件夹在各空间共享。空间不足时核对 `attention` 和具体原因。测试无需删除原件。

### 已有验证边界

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

可在 [Issues](https://github.com/AFangTeam/FangDesk/issues) 自行反馈。不要公开壁纸、文件名、配置、个人寄语、项目数据或完整日志。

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
- `folderState` can be `off`, `review`, `applying`, `deferred`, `positioned`, `partial`, `attention`, `cancelled`, `restoring` or `restored`. Require `desktopReady=true`, `layout.fullScreenDesktopLayer=false` and, for folders, `positioned`, `folderShortcuts=0`, four real folders, verified icon and position fields, and no skipped selections. Check `nativeDesktop.wallpaper`. Do not treat `preserved`, `changed`, `review` or `analysis=fallback` as a matched system image. Folder names and file paths stay out of the status packet.
- For `surprise`, check `clockCentered` and compare `clockCenterX` with `screenCenterX` (tolerance 0.5 pt). The current `motif` must be listed in `skyChoices`. Test `fd sky auto` in a live preview. A request outside the list should fail without changing the theme. [Visual rules](SKY.md)
- The app lives at `~/Applications/FangDesk 0.7.app`. Local files live under `~/Library/Application Support/FangDesk/Series7/`. Profiles use separate UUIDs. `Current` selects one profile. `Ports` and the file journal are shared within this series. Card state, settings and notes also use macOS preferences. The journal contains local filenames. Keep it private and available for recovery.
- Ordinary quit leaves Finder changes in place. For a requested undo from the original desktop, `/bin/zsh -f scripts/setup.zsh restore` opens the local confirmation. This works even after quitting. Only eligible unchanged files are returned. User additions or collisions stay put. Folder names, paths and original image backups are private. Keep the recovery data. Do not remove a profile, folder or journal to undo changes.
- To switch the active profile only, quit from the menu, run `/bin/zsh -f scripts/setup.zsh activate PREVIOUS_UUID` and start again. The app and data are separate from the previous series. After `fresh` the optional viewer-approved `retain-goals 0.6 DRAFT` (or 0.2–0.5) copies wishes and progress only. Use the matching older app for any moves made by that older series.

## Maintainer verification

In a logged-in macOS development environment run `./Tests/run.zsh`. This compiles test code and briefly displays application panels. It uses synthetic file trees, local sample photos, isolated profiles and a one-shot example project. The test build skips Finder placement on the real desktop. The application checks run with the compiler search paths disabled. Calendar checks use fixtures. Test the actual Apple Events and Calendar permission flows on a separate test account. This suite cannot prove that an independent Mac can open the downloaded build.

For a release, start from a clean commit and run `./build.sh release` with Xcode installed on the maintainer machine. Verify both architectures, code signature integrity, the embedded revision, resources and checksums before publishing. Keep the archive and SHA-256 file matched to that tag. Check a public anonymous download separately. Do not replace an existing release.
