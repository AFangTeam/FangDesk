# FangDesk

[简体中文](README.zh-CN.md) · [Cross-Mac test build](https://github.com/AFangTeam/FangDesk/releases/latest) · [中文提示词](docs/PROMPTS.zh-CN.md) · [Setup for agents](docs/AGENT_START.md)

Click the sun to focus. Drop a draft on it to rehearse. Finish a session and four words your agent picked for you appear over the mountains.

![AFang’s mountain desktop with a sun, a 2027 plan, daily tools and four illustrated shortcuts](docs/fangdesk.jpg)

## Give your agent one sentence

Use an agent that can read GitHub and operate **your Mac**. You need macOS 14 or later. Setup uses a prebuilt Apple silicon and Intel app and the tools shipped with macOS. No Xcode, Command Line Tools, Git, Node, Python or model key required. Daily use works offline after you close your agent. Most controls are in Chinese.

```text
Use AFangTeam’s FangDesk on GitHub to set up my 2027 Mac desktop in a separate Space, first asking whether I want AFang’s setup, widgets tailored to my wallpaper or your own original design.
```

| Choose once | What you get | Estimated setup tokens |
|---|---|---|
| AFang’s setup | The original mountains, sun, prompter and side cards, with your own labels, goals and words | Low · ~3–8k |
| Tailor my widgets | Your wallpaper or the mountains. Keep the built-in controls and change their colors, illustrations, backgrounds, sizes and positions | Medium · ~5–15k+ |
| Agent originals | A tool or interaction based on your routines, a life goal and a personal action for a detail in the wallpaper | High · ~12–40k+ |

These are unmeasured planning estimates. Context, revisions and integrations change the cost. Daily use of the host consumes no model tokens. A connected project may have its own costs.

**First open.** This test build is ad hoc signed and has no Apple notarization. macOS may block it. The installer verifies the release checksum and signature integrity. Review [Apple’s guidance](https://support.apple.com/en-us/102445) and decide for yourself. Leave security protections on.

**Choose a regular desktop.** Start from the wallpaper you want to keep. At the guide, press Control–Up Arrow, click + on your primary display and enter the new [Space](https://support.apple.com/guide/mac-help/mh14112/mac), preferably with no widgets. Click **在此桌面打开**. You can also choose an existing empty desktop. Repeat when reopening the app. Only the guide travels across Spaces.

FangDesk shows its own desktop layer below normal app windows. It covers existing icons and widgets there without removing them or changing global settings. Quitting removes the layer. Your Mac still has a shared Desktop folder. A readable wallpaper becomes a local still. Some dynamic or protected images use a fallback gradient.

<details>
<summary>For setup agents · install and verify</summary>

Start with [the short guide](docs/AGENT_START.md). Use only the versioned helpers. Ask once, show the estimated token cost and retain the viewer’s previous choices. Read [native theme options](docs/THEMES.md) or [custom tools](docs/AUTHORING.md) as needed. Never build locally. The viewer chooses the Space, grants permissions, approves a preview and confirms any moves. Verify a live receipt and a real click before claiming success.

</details>

## Or build it one chapter at a time

Each prompt works alone. Continue in the same conversation to add another chapter.

### 1 · Find a file without moving it

```text
Use AFangTeam’s FangDesk on GitHub to give me four illustrated shortcuts below the center of my Mac desktop, grouped by how I find things and matched to my wallpaper, leaving the originals in place.
```

Choose visual grouping. The first time you open a category, you decide whether FangDesk may list eligible top-level items locally. Search a group, open common originals or reveal an item in Finder. This leaves every path intact.

Only choose physical organization if you want to review a local checklist. Moving selected loose files changes paths across Spaces and may sync through iCloud. Exclude linked assets. Recovery returns eligible unchanged files and leaves folders and modified items in place. Finder settings can affect actual folder positions.

### 2 · Put a useful action on each side

```text
Use AFangTeam’s FangDesk on GitHub to design widgets for one daily step I could save and one habit I want to keep, matching my wallpaper and asking one question if you need context.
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

Quit the older app first. Version 0.5 uses a separate app and profiles. With your permission, your agent can carry over wishes and counts from 0.2, 0.3 or 0.4. The original setup stays available. [Try it on another Mac or recover a setup](docs/TESTING.md).

Gallery images use the app’s rendering code and sample inputs. The two night skies in the six-detail grid are illustrated test images evaluated by the same local selector. The other four use bundled photographs. Screen size, scene recognition and typefaces affect the result. AFang’s private workbench, live studio and 3D desk are excluded. The source and test build are available for evaluation. No separate open-source license has been selected. [Credits and terms](NOTICE.md)
