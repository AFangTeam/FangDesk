# 换一台 Mac 验证 · Cross-Mac test

在测试机上复制[完整提示词](PROMPTS.zh-CN.md)的最后一句。选你日常用的、能操作这台 Mac 的 Agent。优先找从没装过 Xcode 或命令行开发工具的 Mac，也欢迎 Intel、不同缩放和多显示器。不要为了测试卸载已有工具。

## 一台机器试一条就有用

每档先看配置预算。完整同款直接使用山景。另两档可保留启动时的壁纸，也可选山景。以下每台任选一档。建议先用「只分组」。

| 路线 | 观察点 |
|---|---|
| 阿方同款 | 检查山景、太阳、侧边原版卡片和四个分类。拖入无隐私的文字或文稿，试试提词器。 |
| 改造 · 保留壁纸 | 请 Agent 把日历改成海绿月亮，再把愿望卡换到另一侧。只保留一个预览。试试翻月、加一、撤销和「切回上次的外观与排版」，刚记录的心愿应保留。 |
| 改造 · 山景 | 确认分类沿用四个原图案。用自己选的本机照片改一张卡，试试还原。 |
| 自由创作 | 确认工具能解决一个真实问题。试一下实际点击，关掉 Agent，重开 App 查询状态。检查互动小物件、生活目标和四个关键词是否像你自己。 |

1. 在主屏按 Control + ↑ 新建普通桌面，切进去点「在此桌面打开」。切回原桌面应看不到 FangDesk 的卡片。新桌面上旧图标和小组件应被遮住，原桌面与退出后的系统设置应不变。记录是否使用「显示桌面」、台前调度或多显示器。遇到原有小组件浮在上方请反馈，不必移除。
2. 选保留壁纸时，注意是否用上了启动时的画面。动态壁纸可能只有静帧或渐变。检查时间的冒号是否在主屏中线。1470 × 956 逻辑点屏幕的中线是 x=735。换一侧放 Dock、拖动时钟、进专注再返回，时间应保持居中。若有多个候选，让 Agent 试一次「保留功能，换一个更安静的元素」，然后取消试试。检查卡片、任务和心愿没有丢失。
3. 从「这一小时」或专注任务点进当天日历。可自由拒绝权限后试手填。若自愿允许完全访问，请用无隐私样本验证较早、全天、重复标题的活动和空白日。修改任务不重开计时。不要公开日程。
4. 右键选 5 分钟。试暂停、暂看桌面、返回和「结束专注」的二次确认。提前结束应跳过结尾。另一次自然走完应直接看到 2027 和四个词，约十秒后恢复。菜单预演不能代替实测。
5. 另可单独验证三个章节能否接续。测试机没有相关记忆时，Agent 应简短追问。预览取消应保留旧方案。如自愿从 0.2、0.3 或 0.4 带入心愿，核对次数和新关键词。不要公开自己的名称或文件。

## 文件和系统弹窗由本人决定

1. 选「只分组」，首次允许查看后，试着搜索并在访达定位一个原件，确认路径不变。想验位置，请在独立测试账户预置四份无关紧要的本地样本，如一张图、一段音频、一份文档和一个压缩包。勿用关联工程素材、公司文件或正在同步的重要文件。
2. 选实际整理，检查清单，第一次点「暂不整理」。确认没有新文件夹或移动。再从菜单栏「预览桌面整理」打开，取消全选，只选测试样本后确认。Finder 可拒绝自动化。请记录实际位置、权限和排序结果。不要为测试改全局设置。
3. 试「撤回文件整理」。无改动的样本应回到桌面，四个文件夹保留。可在另一次测试中修改一份已归档样本，确认撤回时它留在原位。文件恢复需要切回原分类配置。如果原分类目录曾更名、被替换或位置有变，请先人工核对。
4. 系统可能阻止未公证的测试版首次启动。按 [Apple 官方说明](https://support.apple.com/zh-cn/102445)自行判断。不要绕过防护。若受阻，记录停在哪一步即可。日历可拒绝，其他系统权限也由本人处理。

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

- `choose-desktop` needs an ordinary Space. `away` means switch back there. `preview` waits for the viewer. Inspect `workspace`, `folderShortcuts`, `styledWidgets` and `themeState`. A nonzero status exit is intentional until fully ready. `loading` is temporary. `review` means a local decision is pending. `attention` requires a closer look. `stopped` or a stale report never proves a running app. `visualReady` is tracked separately from file work.
- `folderState` can be `off`, `later`, `review`, `deferred`, `previous`, `positioned`, `partial`, `attention` or `restored`. Only a fresh `positioned` indicates the current operation received the expected coordinates. `previous` means a journal exists. `analysis=fallback` means the image could not guide placement. Keep that distinction in feedback.
- For `surprise`, check `clockCentered` and compare `clockCenterX` with `screenCenterX` (tolerance 0.5 pt). The current `motif` must be listed in `skyChoices`. Test `fd sky auto` in a live preview. A request outside the list should fail without changing the theme. [Visual rules](SKY.md)
- The app lives at `~/Applications/FangDesk 0.5.app`. Local files live under `~/Library/Application Support/FangDesk/Series5/`. Profiles use separate UUIDs. `Current` selects one profile. `Ports` and the file journal are shared within this series. Card state, settings and notes also use macOS preferences. The journal contains local filenames. Keep it private and available for recovery.
- To restore a prior visual setup, quit from the menu, run `/bin/zsh -f scripts/setup.zsh activate PREVIOUS_UUID` and start again. Use the original folder set to undo moves. Do not remove Finder directories or clear the journal. For an unwanted setup, quit first. Moving the application to Trash leaves data and existing files in place. The previous release uses its own application and data paths. After `fresh` the optional viewer-approved `retain-goals 0.2 DRAFT` or `retain-goals 0.3 DRAFT` copies wishes and progress only. It leaves the source untouched and uses the new design’s words. An appearance change can be reversed independently via the menu.
- To diagnose an adapter, first verify an ordinary offline card. Test the [writing example](PROJECTS.md) with synthetic state. Confirm the user’s project separately.

## Maintainer verification

In a logged-in macOS development environment run `./Tests/run.zsh`. This compiles test code and briefly displays application panels. It uses synthetic file trees, local sample photos, isolated profiles and a one-shot example project. The test build skips Finder placement on the real desktop. The application checks run with the compiler search paths disabled. Calendar checks use fixtures. Test the actual Apple Events and Calendar permission flows on a separate test account. This suite cannot prove that an independent Mac can open the downloaded build.

For a release, start from a clean commit and run `./build.sh release` with Xcode installed on the maintainer machine. Verify both architectures, code signature integrity, the embedded revision, resources and checksums before publishing. Keep the archive and SHA-256 file matched to that tag. Check a public anonymous download separately. Do not replace an existing release.
