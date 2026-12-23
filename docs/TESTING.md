# 换一台 Mac 验证 · Cross-Mac test

在测试机上复制[完整提示词](PROMPTS.zh-CN.md)的最后一句。选你日常用的、能操作这台 Mac 的 Agent。优先找从没装过 Xcode 或命令行开发工具的 Mac，也欢迎 Intel、不同缩放和多显示器。不要为了测试卸载已有工具。

## 一台机器试一条就有用

| 组合 | 观察点 |
|---|---|
| 同款 × 山景 | 太阳贴合山脊，点按专注能暂停和恢复，拖入一段不含隐私的文字能试读，菜单预演约 12 秒 |
| 同款 × 保留 | 无需写新卡片，心愿可计数，图案避开主体，退出后系统壁纸不变 |
| 共创 × 山景 | 左右留空，不挡中间的太阳与下方四个文件夹，确认新工具能解决你说的问题 |
| 共创 × 保留 | 试一张能撤销的阅读卡，关掉 Agent，重开 App 后再查看记录 |
| 惊喜 × 山景 | 新年计划与日常工具同时存在，日常点按和打开新年信能分开用 |
| 惊喜 × 保留 | 试着只提供一个心愿，看看图案与壁纸是否合拍、能否真的用上、寄语是否写给你 |

每台都记录自由度、用量提示、壁纸、整理意愿是否询问。中途取消应保留原配置。也可以依次使用三个章节，记录前一章的状态，再看后一章是否保留。测试机没有历史记忆时，Agent 应简短追问，不应假装了解你。

## 文件和系统弹窗由本人决定

1. 想只看外观，可以选稍后整理。想验位置，请在独立测试账户预置四份无关紧要的本地样本，如一张图、一段音频、一份文档和一个压缩包。勿用关联工程素材、公司文件或正在同步的重要文件。
2. 选预览，检查清单，第一次点「暂不整理」。确认没有新文件夹或移动。再从菜单栏「预览桌面整理」打开，取消全选，只选测试样本后确认。Finder 可拒绝自动化。请记录实际位置、权限和排序结果。不要为测试改全局设置。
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

- `loading` is temporary. `review` means a local decision is pending. `attention` requires a closer look. `stopped` or a stale report never proves a running app. `visualReady` is tracked separately from file work.
- `folderState` can be `off`, `later`, `review`, `deferred`, `previous`, `positioned`, `partial`, `attention` or `restored`. Only a fresh `positioned` indicates the current operation received the expected coordinates. `previous` means a journal exists. `analysis=fallback` means the image could not guide placement. Keep that distinction in feedback.
- The app lives at `~/Applications/FangDesk 0.3.app`. Local files live under `~/Library/Application Support/FangDesk/Series3/`. Profiles use separate UUIDs. `Current` selects one profile. `Ports` and the file journal are shared within this series. Card state, settings and notes also use macOS preferences. The journal contains local filenames. Keep it private and available for recovery.
- To restore a prior visual setup, quit from the menu, run `/bin/zsh -f scripts/setup.zsh activate PREVIOUS_UUID` and start again. Use the original folder set to undo moves. Do not remove Finder directories or clear the journal. For an unwanted setup, quit first. Moving the application to Trash leaves data and existing files in place. The previous release uses its own application and data paths.
- To diagnose an adapter, first verify an ordinary offline card. Test the [writing example](PROJECTS.md) with synthetic state. Confirm the user’s project separately.

## Maintainer verification

In a logged-in macOS development environment run `./Tests/run.zsh`. This compiles test code and briefly displays application panels. It uses synthetic file trees, local sample photos, isolated profiles and a one-shot example project. The test build skips Finder placement on the real desktop. The application checks run with the compiler search paths disabled. This does not prove an independent Mac can open the downloaded build.

For a release, start from a clean commit and run `./build.sh release` with Xcode installed on the maintainer machine. Verify both architectures, code signature integrity, the embedded revision, resources and checksums before publishing. Keep the archive and SHA-256 file matched to that tag. Check a public anonymous download separately. Do not replace an existing release.
