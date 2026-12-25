# FangDesk2027 for Windows

[简体中文](README.zh-CN.md) · [Download ZIP](https://github.com/AFangTeam/FangDesk2027/releases/download/windows-v0.1.1/FangDesk2027-Windows-0.1.1.zip) · [Release notes and checksum](https://github.com/AFangTeam/FangDesk2027/releases/tag/windows-v0.1.1) · [Agent instructions](../docs/WINDOWS.md) · [Mac app](../README.md)

## Ask your local agent

> Use AFangTeam/FangDesk2027 on GitHub to set up a Windows desktop that suits me.

To go straight to AFang’s mountain wallpaper, interactive sun and matching cards, say this instead.

> Use AFangTeam/FangDesk2027 on GitHub to set up my Windows desktop like AFang’s.

![Windows layout preview with the original mountains, clock, sun and side widgets](../docs/windows-desktop.jpg)

The Windows app rendered this layout with sample data. Folder illustrations show the intended arrangement. Explorer displays the real folders, along with the Recycle Bin, public icons, protected items and anything you leave unchecked.

## First run

Use an agent that can work on your Windows PC, or extract the entire ZIP to a permanent local folder outside the desktop. Open **FangDesk.exe** as a regular user. Keep the other files beside it. You do not need a compiler, administrator privileges, Computer Use or an API key.

Start with Windows 11 x64 and .NET Framework 4.8 or later. This preview is unsigned. Respect security warnings and stop if Windows blocks it. Built-in widgets, the clock and the sun run locally in WPF. Personal HTML cards use the [Microsoft Edge WebView2 Runtime](https://developer.microsoft.com/microsoft-edge/webview2/).

| Choice | What to expect | Estimated agent usage |
|---|---|---|
| AFang’s setup | One review for the original mountain design, focus timer, widgets and local categories | ~3–8k tokens |
| Adapt my desktop | Keep your wallpaper, choose an image or use the mountains. Let your agent tailor colors, art, sizes and tools | ~5–15k+ tokens |
| Let my agent surprise me | Choose a wallpaper. Ask the agent to use the context you allow and invent a useful interaction. The project is a reference | ~12–40k+ tokens |

These are estimates for agent work. The app itself uses no AI tokens. Opening the third option directly in the app loads a plan your agent has prepared. Try `Examples\Postcard.json` for a fictional example.

<details>
<summary>See the Windows setup screen</summary>

![Three design paths in the Windows app](../docs/windows-start.png)

</details>

## Check the move list

![Review each file and its destination on this PC](../docs/windows-review.png)

- Choose where each item should go, or uncheck it. Selected files and whole folders **move** into 3–5 real Explorer folders. This changes paths and may break project references or shortcuts. Uncheck work that depends on its current path.
- Personal `.lnk` and `.url` shortcuts start unchecked. If selected, only the shortcut moves. Public Desktop icons, system items, apps, cloud placeholders and redirected links stay put. OneDrive can sync changes to other devices.
- Personal photos start off. Preview and check individual works locally. Use **Stop showing photos** in the tray to remove them from the current display. FangDesk takes no desktop screenshots and sends no files or pictures to a model.
- The app backs up restorable static wallpaper on the primary monitor. Spotlight, slideshows, spanning and unverified backgrounds stay in place. Explorer keeps its auto-arrange setting. Cards yield to existing icons and reserved areas.
- Choose **Cancel** to leave your desktop unchanged. After you apply, look for the FangDesk icon in the notification area by the clock, including the hidden icons menu.

## Small interactions

| Try this | Result |
|---|---|
| Click the sun, then click again | Start or pause focus. Right-click to end. Finish to reveal 2027 and four words |
| Drop text, TXT or Markdown on the sun or clock | Read in a local teleprompter. Space toggles play, arrows adjust speed, Esc closes |
| Click + on a goal, or right-click the count | Take a step forward or undo one |
| Click **Pick up where I left off** | Leave a note for the next session |
| Choose **Review new files…** in the tray | Reuse your categories without redoing your wallpaper or widgets |
| Double-click the tray icon | Hide or show the widgets for screen sharing |

A paper plane can open a letter in a side widget. The image below shows the Chinese example. The wallpaper artwork has its own shape and click area, separate from the clock.

![Paper plane over a mountain wallpaper and a sealed letter](../docs/windows-plane.jpg)

<details>
<summary>Open the example letter and see the shape library</summary>

![An opened personal letter with fictional copy](../docs/windows-letter.jpg)

![Eighteen wallpaper accents including two custom path examples](../docs/windows-shapes.png)

</details>

## Restore or quit

**Quit** keeps your wallpaper and files in place. To undo, right-click the tray icon and choose **Restore desktop and quit…**. If you already quit, open the app again. Recovery checks file identity and content. Edited loose files, additions to category folders, naming conflicts and later wallpaper changes are preserved. An original folder returns with its contents. Resolve any conflicts before retrying. Keep the app and `%LOCALAPPDATA%\FangDesk2027\Windows` until recovery is complete.

**Switch to previous widgets** only switches profiles. Open the executable again after restarting Windows. The preview does not add a startup task.

## What this preview covers

The layout targets the primary display, respects the taskbar and uses Explorer positions and agent-specified reserved areas. Tell the agent about third-party panels. Try **Refresh layout** after Show Desktop, docking or a scale change.

GitHub-hosted Windows Server 2025 checks cover real Explorer folders and wallpaper, isolated file recovery, WPF, offline HTML cards and a launch from the extracted package. The hosted shell did not reliably restore a minimized test window on a second Show Desktop command, even with the app closed. Reopen the window from the taskbar if necessary. Two consecutive Win+D presses on a physical PC, Windows 10/11 devices, mixed-DPI setups, managed devices and live OneDrive sync still need field testing. Please redact names, paths, photos and private text when reporting issues.

### For contributors

On Windows, use the .NET 10 SDK pinned in [global.json](global.json) and run `.\Windows\build.ps1` from a clean checkout in PowerShell 7. The [manual workflow](../.github/workflows/windows-preview.yml) runs the locked build. Local checks put their fixture files under the temporary directory. Only a disposable GitHub-hosted Windows runner for this repository exercises the real shell with synthetic items and restores its wallpaper. The installed application has no test switch. The [agent guide](../docs/WINDOWS.md) covers profiles, local HTML and receipt fields.

[MIT license](../LICENSE) for project code, examples and documentation. See [credits](../NOTICE.md) for photographs and dependencies.
