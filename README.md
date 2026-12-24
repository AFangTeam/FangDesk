# FangDesk

[简体中文](README.zh-CN.md) · [Cross-Mac test build](https://github.com/AFangTeam/FangDesk/releases/latest) · [中文提示词](docs/PROMPTS.zh-CN.md) · [Setup for agents](docs/AGENT_START.md)

Click the sun to focus. Drop a draft on it to rehearse. Finish a session and four words your agent picked for you appear over the mountains.

![AFang’s mountain desktop with a sun, a 2027 plan, daily tools and four illustrated shortcuts](docs/fangdesk.jpg)

## Give your agent one sentence

Use an agent with GitHub access, local file editing and shell execution on macOS 14 or later. The prebuilt Apple silicon and Intel app needs no Computer Use, Xcode, Command Line Tools, Git, Node, Python or model key for ordinary setup. Daily use works offline after you close your agent. Most app controls are in Chinese.

```text
Use AFangTeam’s FangDesk on GitHub to set up my 2027 Mac desktop in one go, letting me choose AFang’s original design, a makeover of my desktop or an original design by you.
```

| Choose once | What you get | Estimated setup tokens |
|---|---|---|
| AFang’s setup | Original mountains, sun, prompter, widget style and arrangement in one pass, with your own shortcuts, goals and words | Low · ~3–8k |
| Tailor my widgets | Your wallpaper or the mountains. Keep the built-in controls and change their colors, illustrations, backgrounds, sizes and positions | Medium · ~5–15k+ |
| Agent originals | A tool or interaction based on your routines, a life goal and a personal action for a detail in the wallpaper | High · ~12–40k+ |

These are unmeasured planning estimates. Context, revisions and integrations change the cost. Daily use of the host consumes no model tokens. A connected project may have its own costs.

**First open.** This test build is ad hoc signed and has no Apple notarization. macOS may block it. The installer verifies the release checksum and signature integrity. Review [Apple’s guidance](https://support.apple.com/en-us/102445) and decide for yourself. Leave security protections on.

**One design choice for classic.** The other two routes ask which wallpaper to use. Keep your current one, select a local picture or use AFang’s mountains. Your agent handles colors, layout and personal details. A new Mac can start with neutral defaults.

### Already have Mac widgets?

This separate choice appears only when native widgets are detected.

| Choice | Result |
|---|---|
| **Keep & blend** · recommended | Stay on this desktop. Keep the originals. With your permission your agent can inspect relevant widget images and skip duplicate tools. |
| **Rearrange** | See a numbered proposal first. Move originals yourself or explicitly authorize an agent to use Computer Use. Each deletion needs a separate confirmation. |
| **New desktop** | Press Control–Up, click + on the main screen, enter the new [ordinary Space](https://support.apple.com/guide/mac-help/mh14112/mac) and click 在此桌面打开. Native widgets may appear there too, so the host measures again. |

If none are visible, setup checks once more after the design choices. If still undetected, it skips this question and guides you to a new regular desktop. Off-screen records are never used for capture or placement. Visible window geometry is a heuristic. You may provide a redacted screenshot or describe areas to leave clear. Geometry alone cannot identify a widget’s purpose.

![Suggested rearrangement for two example native widgets](docs/reflow.png)

The wallpaper sits below Finder icons and ignores clicks. Each folder has a separate click area. The host places side tools around existing widgets and reduces optional cards when space runs out. The clock stays centered and reports a blocked axis when it cannot fit. Focus has its own foreground view. Windows stay in the selected Space. Quitting leaves system wallpaper and widget settings intact.

![Illustrated blend using two numbered placeholders, a centered clock and the live shelf](docs/blend.jpg)

The numbered areas are synthetic examples. See [live layout controls and validation](docs/LAYOUT.md).

<details>
<summary>For setup agents · install and verify</summary>

Start with [the short guide](docs/AGENT_START.md). Use the pinned prebuilt route. Share the token estimates and retain previous answers. Read [layout controls](docs/LAYOUT.md), [theme options](docs/THEMES.md) or [custom tools](docs/AUTHORING.md) as needed. Apply the initial design directly. Keep screenshot consent, macOS dialogs, system widget changes and real file moves under viewer control.

</details>

## Or build it one chapter at a time

Each prompt works alone. Continue in the same conversation to add another chapter.

### 1 · Find a file without moving it

```text
Use AFangTeam’s FangDesk on GitHub to give me four illustrated shortcuts to everyday folders and file groups below the center of my desktop, matching the wallpaper and keeping originals in place.
```

The shelf mixes real directory shortcuts with local categories. Downloads opens Finder. A category can show eligible top-level desktop items after permission on first browse. Search it, open common originals or reveal an item in Finder.

For optional file moves request a separate categories-only profile and review the checklist yourself. Moving loose files changes paths across Spaces and may sync through iCloud. Avoid linked assets. Recovery returns eligible unchanged files and leaves folders and modified items in place.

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

Quit the older app first. Version 0.6 uses a separate app and profiles. With your permission your agent can carry over wishes and counts from 0.2, 0.3, 0.4 or 0.5. Your original setup stays available. [Try another Mac or recover a setup](docs/TESTING.md).

Gallery images use the app’s rendering code and sample inputs. The two night skies in the six-detail grid are illustrated test images evaluated by the same local selector. The other four use bundled photographs. Screen size, scene recognition and typefaces affect the result. AFang’s private workbench, live studio and 3D desk are excluded. The source and test build are available for evaluation. No separate open-source license has been selected. [Credits and terms](NOTICE.md)
