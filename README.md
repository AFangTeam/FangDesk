# FangDesk

[简体中文](README.zh-CN.md) · [Cross-Mac test build](https://github.com/AFangTeam/FangDesk/releases/latest) · [中文提示词](docs/PROMPTS.zh-CN.md) · [Setup for agents](docs/AGENT_START.md)

Put screenshots, archives and documents into real Finder folders. Quit FangDesk and you can still open the folders, drag files into them and search them.

Click the sun to focus. Drop a draft on it to rehearse. Finish a session and four words your agent picked for you appear over the mountains.

![AFang’s mountain desktop with a sun, a 2027 plan, daily tools and four Finder folder illustrations](docs/fangdesk.jpg)

## Give your agent one sentence

Use an agent with GitHub access, local file editing and shell execution on macOS 14 or later. The prebuilt Apple silicon and Intel app needs no Computer Use, Xcode, Command Line Tools, Git, Node, Python or model key for ordinary setup. Daily use works offline after you close your agent. Most app controls are in Chinese.

```text
Use AFangTeam’s FangDesk on GitHub to keep my existing widgets, sort loose files into real Finder folders with an undo option, and set up my 2027 Mac desktop in the style I choose.
```

| Choose once | What you get | Estimated setup tokens |
|---|---|---|
| AFang’s setup | Original mountains, sun, prompter, widget style and arrangement in one pass, with your own categories, goals and words | Low · ~3–8k |
| Tailor my widgets | Your wallpaper or the mountains. Keep the built-in controls and change their colors, illustrations, backgrounds, sizes and positions | Medium · ~5–15k+ |
| Agent originals | A tool or interaction based on your routines, a life goal and a personal action for a detail in the wallpaper | High · ~12–40k+ |

These are unmeasured planning estimates. Context, revisions and integrations change the cost. Daily use of the host consumes no model tokens. A connected project may have its own costs.

**First open.** This test build is ad hoc signed and has no Apple notarization. macOS may block it. The installer verifies the release checksum and signature integrity. Review [Apple’s guidance](https://support.apple.com/en-us/102445) and decide for yourself. Leave security protections on.

**One design choice for classic.** The other two routes ask which wallpaper to use. Keep your current one, select a local picture or use AFang’s mountains. Your agent handles colors, layout and personal details. A new Mac can start with neutral defaults.

## Review once, then use Finder

1. Start on the regular Mac desktop you use. macOS may ask for Desktop folder access and permission to automate Finder. You control those prompts.
2. Review the local **file → destination** list. Change a destination or uncheck any file. Common project sources start unchecked. One click excludes potential media assets. Moving changes paths and may affect iCloud sync or break project links. Only **整理并应用** applies the changes. Cancel leaves files and wallpaper alone.
3. FangDesk moves eligible top-level files and leaves existing folders, links and incomplete downloads alone. A new directory gets an unused name before you review it. Finder controls icon size and sorting. Stacks, automatic sorting or occupied space may prevent lower-center placement. FangDesk reports this and leaves the settings alone.
4. Your selected photo or the mountains can become the system wallpaper on this desktop’s main display after a verified local backup. If the current image cannot be backed up, FangDesk leaves it in place. Choose **Keep** for dynamic, shuffled or multi-display arrangements.

**Quit** hides FangDesk’s own tools. The folders and system wallpaper remain. All Spaces share the same Desktop files.

**Undo** from the original desktop with the menu bar’s **还原原桌面并退出…**, or ask your agent to request restoration and confirm locally. It returns unchanged files moved in this series when their previous names are free, attempts to restore icon positions and retires its own empty folders. Edits, new content and both sides of any name conflict are preserved. Inspect exceptions locally. A wallpaper you chose later wins. Keep the app and its local recovery data until you finish.

### Already have Mac widgets?

**Keep & blend** runs by default on the current desktop. FangDesk places its side tools around existing windows, leaves the clock centered and drops optional cards when space runs out. Geometry alone cannot identify a widget’s purpose. Describe it or explicitly allow a limited crop to avoid duplicate tools. No screenshot is required for placement.

![Two numbered native placeholders next to live-style cards and a centered clock](docs/blend.jpg)

Two optional paths are available by request.

- **Rearrange** shows a numbered proposal. Move originals yourself or authorize an agent to help. Each deletion requires separate consent.
- **New desktop** guides you through [Mission Control](https://support.apple.com/guide/mac-help/mh14112/mac). A new regular Space may still show the same widgets. Desktop files are shared.

![Proposed arrangement with one suggested move](docs/reflow.png)

<details>
<summary>For setup agents · install and verify</summary>

Start with [the short guide](docs/AGENT_START.md). Use the pinned prebuilt route. Share the token estimates and retain previous answers. Read [layout controls](docs/LAYOUT.md), [theme options](docs/THEMES.md) or [custom tools](docs/AUTHORING.md) as needed. Use a single local review for real changes. Keep screenshot consent, macOS dialogs, system widget changes and real file moves under viewer control.

</details>

## Or build it one chapter at a time

Each prompt works alone. Continue in the same conversation to add another chapter.

### 1 · Organize real files

```text
Use AFangTeam’s FangDesk on GitHub to sort loose desktop files into four real Finder folders styled to match the wallpaper. Center them near the bottom, let me check the moves first and keep an undo record.
```

Your agent proposes four short names and sorting rules. Review new files later with **整理新增文件…** in the menu bar. No background watcher moves incoming files.

### 2 · Put a useful action on each side

```text
Use AFangTeam’s FangDesk on GitHub to design a daily shortcut and a habit I can keep on the sides of my desktop, using my wallpaper, existing widgets and routine.
```

![A color-matched wish counter, calendar, next-hour planner, year tracker and album](docs/native.jpg)

Try “Give my calendar a pale sea-green background with a moon and move it left. Keep my events.” Your agent can edit [a small theme file](docs/THEMES.md) while you try the controls. Ask for revisions in **one live preview**. Keep or undo the look. The menu also lets you switch back to the last appearance and layout without rolling back your progress.

The three Mac-style footprints are 164 × 164, 344 × 164 and 344 × 344 points. The app uses desktop panels outside WidgetKit. Your agent can also write [an offline HTML widget](docs/AUTHORING.md), such as [a reading log and a break timer](docs/creative.jpg), or connect a [local project you approve](docs/PROJECTS.md).

### 3 · Make the wallpaper do something

```text
Use AFangTeam’s FangDesk on GitHub to keep my clock centered near the top, tuck a useful daily action into the light and space of my wallpaper and reveal 2027 with four words you chose for me when focus ends.
```

**The clock stays centered near the top of the main display.** Tools sit at the sides. Your agent chooses one detail that fits the wallpaper and gives it a daily use.

![Clock details in order, sunset, crescent, ripples, arc, stars and glint](docs/elements.jpg)

A sun can slip behind a mountain ridge. A click on [a ripple](docs/gift.jpg) can save a note for tomorrow. On a busy skyline, a single glint is enough. Try “Keep the action but make the mark quieter.” You can also right-click the clock and choose **壁纸元素** when multiple marks fit. [How FangDesk picks the options](docs/SKY.md)

![Focus with a sun setting behind the peak and controls to pause, see the desktop or end the timer](docs/focus.jpg)

Focus is also available from the menu. Click the task to pick an event from today or type your own. Reading events needs Calendar full access. Editing the title and viewing the desktop both keep the timer running. Ending a session early requires confirmation in the focus view.

![The timer finishes and 2027 appears with four personal keywords](docs/finale.jpg)

Let the timer reach zero. **2027 and four personal words appear directly** for about ten seconds. Ending early skips the reveal. Your agent chooses the words during setup using only what you have shared or allowed it to remember.

## Upgrading and testing

Quit the older app first. Version 0.7 uses a separate app and profiles. With your permission your agent can carry over wishes and counts from versions 0.2 through 0.6. Your original setup stays available. [Try another Mac or recover a setup](docs/TESTING.md).

Gallery images use sample inputs and illustrate Finder icon sizes and labels. The two night skies in the six-detail grid are illustrated test images evaluated by the same local selector. The other four use bundled photographs. Screen size, scene recognition and typefaces affect the result. AFang’s private workbench, live studio and 3D desk are excluded. The source and test build are available for evaluation. No separate open-source license has been selected. [Credits and terms](NOTICE.md)
