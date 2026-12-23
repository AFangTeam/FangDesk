# 换一台 Mac 怎么测 · Testing on another Mac

请在要测试的 Mac 上，把这一句话发给能操作本机的 Agent。

```text
请按 https://github.com/AFangTeam/FangDesk 的说明，带我选择并配置我的 Mac 桌面。
```

每台设备试一组就有用。优先试从未装过 Xcode 或命令行开发工具的 Mac。不要为了测试卸载已有工具。

| 组合 | 重点观察 |
|---|---|
| 阿方同款 × 阿方山景 | 太阳和山脊是否对齐，专注能否暂停、继续，菜单里的 12 秒预演能否结束 |
| 全新组件 × 保留壁纸 | 试一张「今天浇过花了吗」卡片，点击、撤销后再点一次，重新载入 HTML 后是否记得选择 |
| 新年惊喜 × 保留壁纸 | 分享一个你愿意使用的具体细节，观察图案会不会挡住主体，点信封看完 12 秒，再试普通专注 |

每种组合都检查一次选项和 Token 提示是否在安装前出现。两次选择中途取消，不应更改应用和当前配置。选保留壁纸时，留意 Agent 有没有如实说明图片读取失败。选山景时，退出应用后应恢复之前的桌面。关闭 Agent 后，日常操作仍然可用。

**首次打开由你决定。** 如果系统拦截，记录系统提示和停在哪一步即可。不要关闭系统防护或让 Agent 代点。日历可以拒绝。看见安装成功不代表打开成功。

## 建议的反馈格式

只提供愿意公开的内容。请勿上传整份日志、配置、壁纸或个人寄语。需要反馈时可以使用 [Issues](https://github.com/AFangTeam/FangDesk/issues)。

```text
macOS 版本 / 芯片 / 屏幕分辨率或缩放
Agent 名称 / 此前是否装有开发工具
选了哪两项 / 是否出现预算和选择题
下载校验 / 首次启动 / 画面与点击 / 退出恢复
如果没通过，写下停在哪一步、提示原文和预期表现
可选：Agent 提供的实际用量，以及是否包含排错
```

## Independent installation

Use the one-sentence prompt in the [English README](../README.md). A Mac that has never had developer tools installed is particularly helpful. Leave existing tools in place. Try classic with mountains, a new persistent card with your wallpaper, or a gift over a personal image. Check the two questions, cancellation, macOS warnings, element placement, a real click, persistence and quit. If you choose to share a result, include the OS, CPU family, scale, agent, choices, exact failing step and sanitized error. Never post a personal letter or desktop screenshot without reviewing it.

## Maintainer evidence

On a logged-in development Mac with Xcode, run `Tests/run.zsh`. It briefly shows desktop panels and reads the primary wallpaper locally. Generated results stay in a unique `.build/test.*` directory. This checks simulated answers to both prompts, validation, six route/background combinations, generated AppKit scenes, WebKit interaction and state, focus controls, a timed New Year reveal and the original wallpaper setting after teardown. The app test process runs with an empty developer-tool search path. It cannot prove Gatekeeper behavior or another Mac's installation.

Use `./build.sh release` for the universal binary. Package only the resulting app and preserve the signed bundle. Verify the archive's SHA-256 against the release. Source revisions are embedded as `FDRevision`. No viewer has to run these maintainer steps.
