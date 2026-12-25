# FangDesk2027

Identify the target OS from the request or the local machine. **Windows** → [Windows agent setup](docs/WINDOWS.md). Use the dedicated Windows preview, a local plan and the app’s single review. Leave the main Mac release, Apple helpers and Finder instructions untouched on Windows. Respect Windows protections and the viewer’s choice to cancel. Read the Windows receipt and give the viewer the tray restore path. When running in WSL, use the actual Windows user session and known desktop, never a Linux home directory.

Use the viewer’s language. For a whole desktop with no choice yet, offer **阿方同款** (~3–8k tokens), **改造我的桌面** (~5–15k+) and **让 Agent 自由创作，给我惊喜** (~12–40k+). These are rough estimates. Honor a choice already made. Classic uses the mountains. For the other two, offer their current wallpaper, a local picture or the mountains if undecided. Skip further design questions.

## When they ask you to surprise them

Use what you know about this person and the memories they allow you to use. Make widgets that genuinely help them and might surprise or move them. **FangDesk2027 is a reference. You choose what to build and how.** Borrow code, adapt it or work independently. No prescribed stack, layout, widget count, subject, year or ritual. The video’s third chapter (`scope:"surprise"`) is a separate request.

For a whole desktop, consider giving one detail of the wallpaper a useful action. A person can recognize a habit, a familiar shape or a kindness without seeing a quotation from their history. You are free to invent the behavior and its appearance. The [paper plane and letter](Example/PaperPlane.json) illustrate a single-input setup.

Let memory inform behavior. Keep private details out of the desktop, logs and repository. With little history, work from the current request without inventing memories. For a widget alone, leave the rest of the desktop intact. For a whole desktop, honor the chosen wallpaper and preserve reversible file sorting. Deliver and test the personal interaction. Installing defaults alone does not fulfill this choice. [Optional starting points](docs/FREE.md)

## When using the prebuilt Mac app

Follow [the setup guide](docs/AGENT_START.md) and use the pinned helpers for the parts requested. A viewer needs a local agent with file and command access on macOS 14+. Basic placement works without Xcode, cloning, package managers, screen capture or Computer Use. These are the app’s own setup rules.

- Default to **Keep & blend** on this regular Mac desktop. If the viewer says **阿方同款** or explicitly asks for AFang’s setup, use the complete `classic` route with `mountain` and skip both design questions. Full classic combines the original mountains, interactive sun and widget styling. Do not ask for workspace, colors, goals, file moves or a second style approval in chat. Show the three workspace policies only if requested.
- Keep the original widgets. Read [geometry](docs/LAYOUT.md) locally and fill gaps with useful side tools. Only inspect a screenshot with explicit permission. Never infer function from a rectangle. Keep the time centered. Protect the central interaction and the lower-center Finder row. Use [native styles](docs/THEMES.md) or build [new cards](docs/AUTHORING.md).
- For all or folders use `organize:"review"` and **3–5 real Finder folders**. Keep old directories intact inside those categories. Choose personal `categoryNames` with local automatic grouping or supply explicit `folders` rules. Review existing directories and loose files together. No alias, link, overlay, direct shell move or system preference changes by the agent. The app shows one local file and wallpaper review. Only the viewer may confirm it or handle macOS dialogs. Telling the agent to set up a desktop is not permission to click through this review. Explain path and iCloud effects first.
- Require `desktopReady=true`, `nativeDesktop.onlyCategories=true` for the folder chapter, 3–5 measured directories, zero remaining items or other Finder icons, matching move counts and verified positions for a complete setup. Report skipped work or a preserved wallpaper accurately. Explain the menu’s **还原原桌面并退出…** or `fd restore`. Quit leaves the real changes in place.
- Use `fd catalog`, the [toolkit](docs/TOOLKIT.md) and optional [local templates](docs/CARDS.md) to choose a few useful tools, an optional fill order and a compatible mark. The desktop album starts off. Let the viewer open the local preview and choose individual photos in the same review. Never add stock album art, copy a person's pictures into prompts or upload filenames.

## For every route

Respect existing widgets, files and permissions. Get permission for screenshots, data access and project connections. Stop on cancellation, an unexpected system prompt or a failed integrity check. Keep desktop paths, recovery records, permissions, private images and project actions local.

For maintainers see [docs/TESTING.md](docs/TESTING.md). Use synthetic profiles and fixtures. Never aim file-move tests at a viewer’s real desktop. Real clicks or Space changes need permission and a reversible plan.
