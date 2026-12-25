# FangDesk2027

[简体中文](README.zh-CN.md) · [Cross-Mac test build](https://github.com/AFangTeam/FangDesk2027/releases/latest) · [中文提示词](docs/PROMPTS.zh-CN.md) · [Setup for agents](docs/AGENT_START.md) · [MIT](LICENSE)

Recreate AFang’s desktop or give your agent creative freedom to build something for you. The code, examples and guides are open for reuse, including commercial projects.

## Watch the Video

[![2027，让 AI定制你的 Mac 桌面🙋‍♂️ (Chinese audio)](docs/video-cover.jpg)](https://www.youtube.com/watch?v=fIl-G5iYd-k)

[Watch on YouTube · 阿方EricFang](https://www.youtube.com/watch?v=fIl-G5iYd-k) · [Watch on Bilibili · 阿方mini](https://www.bilibili.com/video/BV1wqStzxEyc/)

Video language: Mandarin Chinese.

**Windows preview** · [Download the Windows ZIP](https://github.com/AFangTeam/FangDesk2027/releases/download/windows-v0.1.1/FangDesk2027-Windows-0.1.1.zip) · [First steps and undo](Windows/README.md) · [Setup for Windows agents](docs/WINDOWS.md)

> Use AFangTeam/FangDesk2027 on GitHub to set up a Windows desktop that suits me.

The Windows app works with real Explorer folders, a sun that sets as you focus and personal widgets on the main display. Review moves locally and restore from the notification area. The preview is unsigned. Respect Windows security prompts.

[![Native Windows layout preview of the interactive mountain desktop](docs/windows-desktop.jpg)](Windows/README.md)

## macOS

The prebuilt app aims for just **3–5 real Finder folders** on your Mac desktop. Keep whole projects together and give loose files a home. The folders stay searchable after you quit. FangDesk2027 reports protected or unchecked items that remain.

Click the sun to focus. Drop a draft on it to rehearse. Finish a session and four words your agent picked for you appear over the mountains.

![AFang’s mountain desktop with a sun, a 2027 plan, daily tools and four Finder folder illustrations](docs/fangdesk.jpg)

## Give your agent one sentence

To choose between three approaches, start here.

> Use AFangTeam/FangDesk2027 on GitHub to set up a Mac desktop that suits me.

For the complete setup in the video, skip straight to this prompt.

```text
Use AFangTeam/FangDesk2027 on GitHub to set up my Mac desktop like AFang’s.
```

Use an agent with GitHub access, local file editing and shell execution on macOS 14 or later. The prebuilt Apple silicon and Intel app needs no Computer Use, Xcode, Command Line Tools, Git, Node, Python or model key for ordinary setup. Daily use works offline after you close your agent. Most app controls are in Chinese. Independent projects may have their own requirements.

| Choose once | What you get | Estimated setup tokens |
|---|---|---|
| AFang’s setup | Original mountains, sun, prompter, widget style and arrangement in one pass, with your own categories, goals and words | Low · ~3–8k |
| Tailor my widgets | Your wallpaper or the mountains. Keep the built-in controls and change their colors, illustrations, backgrounds, sizes and positions | Medium · ~5–15k+ |
| Let my agent surprise me | Your agent draws on shared memories to make widgets that genuinely help you and might move you. It chooses what to make and how. This project is just a reference | High · ~12–40k+ |

These are unmeasured planning estimates. Context, revisions and integrations change the cost. Daily use of the host consumes no model tokens. A connected project may have its own costs.

The current app is **FangDesk 0.9**. It uses your existing 0.7 or 0.8 recovery journal. Keep older profiles in place and quit any older instance before starting 0.9.

**First open.** This test build is ad hoc signed and has no Apple notarization. macOS may block it. The installer verifies the release checksum and signature integrity. Review [Apple’s guidance](https://support.apple.com/en-us/102445) and decide for yourself. Leave security protections on.

**Asking for AFang’s setup selects the classic route and mountain wallpaper.** The other two routes ask which wallpaper to use. Keep your current one, select a local picture or use AFang’s mountains. Your agent handles the design. It uses only memories you permit or the current request if you have no shared history. FangDesk does not read your chats.

## Let the wallpaper do some of the work

Keep your clock in the center. Let a detail in the picture respond to a tap. The app can tuck an aurora behind a ridge, scatter fireflies among trees, send birds past a treetop or light up reflections below the shore.

![Four photographic wallpaper tests with the clock and interactive artwork placed independently](docs/immersive.jpg)

The same app chose all four compositions from [public sample photos](NOTICE.md). The colors and positions follow the local crop. A busy scene may keep only a glint. Personal wallpapers stay on the Mac. [See the 18 options and design a shape](docs/SKY.md).

## What could your agent make?

To go straight to a personal widget, try this.

> Use AFangTeam/FangDesk2027 on GitHub as a reference and surprise me with widgets that help me, based on what you know about me.

Imagine telling your agent, “By the time I finish work in London and think of calling home, everyone in Shanghai is asleep.”

Your agent could find 20 minutes when your lunch break overlaps with your family’s evening. One click shows that tomorrow at 11:30 in London works out to 19:30 in Shanghai in this winter example.

<p><img src="docs/call-home.png" width="312" alt="London at 16:12 and Shanghai just after midnight"> <img src="docs/call-home-next.png" width="312" alt="A call suggested during a London lunch break and Shanghai evening"></p>

This fictional example runs in a browser from [one HTML file](Example/CallHome.html). It uses example routines, never reads a calendar or places a call, and stays out of default installs. Your agent can [borrow code](docs/FREE.md), change the interaction or build independently.

### A little paper plane, a letter for later

Imagine a photographer who always watches the sunset through a lens. Their agent draws a paper plane over the hills. Tap it and a letter opens on the right. “Next time, keep a few minutes for yourself. You don’t have to film them for anyone.”

![One paper plane wired to a personal letter, with four illustrative Finder folders](docs/paper-plane.jpg)

<p><img src="docs/postcard.png" width="287" alt="Letter before a tap"> <img src="docs/postcard-open.png" width="287" alt="The private note after opening"></p>

Prefer something practical? A tap on the wallpaper can show the next train you could catch or highlight what you still need to pack.

<p><img src="docs/next-train.png" width="344" alt="Leave by 17:30 for a 17:48 train in a fictional timetable"> <img src="docs/pack.png" width="344" alt="A packing list that resets each day"></p>

With [a few lines of data](docs/CARDS.md), your agent can adapt all four HTML cards in the same setup. The train needs a known timetable. The note uses ordinary text stored locally. Your agent can also build something completely different. [Try the paper plane input](Example/PaperPlane.json).

## Same request, different desktops

A writer gets three categories for drafts, visual references and correspondence. A note and a short break fit the right side when there’s no photo to show.

![Writer example with three Finder categories and a note for tomorrow](docs/writer.jpg)

A photographer separates shots, edits, references, client paperwork and backups. Their own work gets a place beside a one-click palette.

![Photographer example with five categories and a sample local photo](docs/photographer.jpg)

These are app renders from fictional profiles. The photos stand in for local work. Finder sizes and labels are illustrative. The mountain wallpaper is the only photo shipped in the app.

## Review once, then use Finder

1. Start on the regular Mac desktop you use. macOS may ask for Desktop folder access and permission to automate Finder. You control those prompts.
2. Review the local **folder or file → destination** list. Eligible items start checked, up to 2,000 per review. Folders move intact. Edit destinations, uncheck active projects or exclude folders and possible assets together. Moving changes paths and may affect iCloud sync or break project links. Only **整理并应用** applies the changes. Cancel leaves files and wallpaper alone.
3. Check the expected leftovers before accepting. Apps, links, incomplete downloads and unavailable cloud items stay in place. A name collision gets an unused label before review. Finder controls icon size and sorting. Stacks, automatic sorting or occupied space may prevent lower-center placement. FangDesk2027 reports this and leaves the settings alone.
4. Your selected photo or the mountains can become the system wallpaper on this desktop’s main display after a verified local backup. If the current image cannot be backed up, FangDesk2027 leaves it in place. Choose **Keep** for dynamic, shuffled or multi-display arrangements.

**Desktop photos are off by default.** Choose **预览并勾选我的作品** for a local preview of up to five images from checked files and the first level of checked folders. New photos start unchecked. Select each one you want to show and confirm with the moves. Screen recordings and screen sharing can show those pictures too. An empty album makes room for another tool.

Leaving the preview closed on later runs keeps your previous choices. When reloading, FangDesk2027 skips changed or unavailable images and reports the count in its menu. Choose **停止展示桌面作品** to stop displaying desktop picks or **添加我的照片…** to choose a different image, including one organized in a previous version.

**Quit** hides FangDesk2027’s own tools. The folders and system wallpaper remain. All Spaces share the same Desktop files.

**Undo** from the original desktop with the menu bar’s **还原原桌面并退出…**, or ask your agent to request restoration and confirm locally. It moves original directories back with current contents, returns unchanged loose files, attempts to restore icon positions and retires its own empty folders. Changed loose files, additions directly inside a category and both sides of any name conflict stay safe. Inspect exceptions locally. A wallpaper you chose later wins. Keep the app and its local recovery data until you finish.

### Already have Mac widgets?

**Keep & blend** runs by default on the current desktop. FangDesk2027 places its side tools around existing windows, leaves the clock centered and drops optional cards when space runs out. Geometry alone cannot identify a widget’s purpose. Describe it or explicitly allow a limited crop to avoid duplicate tools. No screenshot is required for placement.

![Two numbered native placeholders next to live-style cards and a centered clock](docs/blend.jpg)

Two optional paths are available by request.

- **Rearrange** shows a numbered proposal. Move originals yourself or authorize an agent to help. Each deletion requires separate consent.
- **New desktop** guides you through [Mission Control](https://support.apple.com/guide/mac-help/mh14112/mac). A new regular Space may still show the same widgets. Desktop files are shared.

![Proposed arrangement with one suggested move](docs/reflow.png)

<details>
<summary>For setup agents · install and verify</summary>

Start with [the short guide](docs/AGENT_START.md). Honor [creative freedom](docs/FREE.md) on the third choice. Use the pinned helpers for the prebuilt app. Share the token estimates and retain previous answers. Read [layout controls](docs/LAYOUT.md), [theme options](docs/THEMES.md) or [custom tools](docs/AUTHORING.md) as needed. Use a single local review for real changes. Keep screenshot consent, macOS dialogs, system widget changes and real file moves under viewer control.

</details>

## Or build it one chapter at a time

Each prompt works alone. Continue in the same conversation to add another chapter.

### 1 · Organize real files

```text
Use AFangTeam/FangDesk2027 on GitHub to group my existing desktop folders and loose files into 3–5 real Finder folders based on what I do and what’s there. Center them near the bottom, let me check the moves and keep an undo record.
```

Your agent supplies terms and rules you use. The Mac groups top-level names and types locally. For an ambiguous directory like “20261201” it can sample a few first-level file extensions without reading contents. No list of file names needs to reach a model. Use **整理新增文件与文件夹…** in the menu bar for a later batch. No background watcher moves incoming files.

### 2 · Put a useful action on each side

```text
Use AFangTeam/FangDesk2027 on GitHub to fit tools around my wallpaper and existing widgets. Save me a step, help me stick to a goal and show the pieces I pick where they fit.
```

![Six built-in tools for a note, water log, habit, palette, break and event](docs/utilities.jpg)

[Choose from six more built-ins](docs/TOOLKIT.md) for a handoff note, a water log, a seven-day habit, palette copying, a one-minute break or an important date. Your agent can rank optional tools to fill gaps. An empty album makes room for another useful tool.

![A color-matched wish counter, calendar, next-hour planner, year tracker and album](docs/native.jpg)

Try “Give my calendar a pale sea-green background with a moon and move it left. Keep my events.” Your agent can edit [a small theme file](docs/THEMES.md) while you try the controls. Ask for revisions in **one live preview**. Keep or undo the look. The menu also lets you switch back to the last appearance and layout without rolling back your progress.

In the prebuilt app, the three Mac-style footprints are 164 × 164, 344 × 164 and 344 × 344 points. The app uses desktop panels outside WidgetKit. Your agent can also write [an offline HTML widget](docs/AUTHORING.md), such as [a reading log and a break timer](docs/creative.jpg), or connect a [local project you approve](docs/PROJECTS.md).

### 3 · Make the wallpaper do something

```text
Use AFangTeam/FangDesk2027 on GitHub to center the clock near the top, give one detail in my wallpaper a daily action, and reveal 2027 and four words chosen for me when focus ends.
```

**The clock stays centered near the top of the main display.** Tools sit at the sides. Your agent chooses one detail that fits the wallpaper and gives it a daily use.

![Four possible interactions with birds, a sprig, a sailboat or a ringed planet](docs/marks.jpg)

A sprig can check off a habit. A boat can save a note for tomorrow. Start a one-minute break with birds in open sky or a ringed planet at night. A busy scene gets a quieter mark.

![Clock details in order, sunset, crescent, mist rainbow, arc, stars and glint](docs/elements.jpg)

A sun can slip behind a mountain ridge. A click on [a rainbow in the spray](docs/gift.jpg) can save a note for tomorrow. On a busy skyline, a single glint is enough. Try “Keep the action but make the mark quieter.” You can also right-click the clock and choose **壁纸元素** when multiple marks fit. [How FangDesk2027 picks the options](docs/SKY.md)

![Focus with a sun setting behind the peak and controls to pause, see the desktop or end the timer](docs/focus.jpg)

Focus is also available from the menu. Click the task to pick an event from today or type your own. Reading events needs Calendar full access. Editing the title and viewing the desktop both keep the timer running. Ending a session early requires confirmation in the focus view.

![The timer finishes and 2027 appears with four personal keywords](docs/finale.jpg)

Let the timer reach zero. **2027 and four personal words appear directly** for about ten seconds. Ending early skips the reveal. Your agent chooses the words during setup using only what you have shared or allowed it to remember.

## Upgrading and testing

Quit the older app first. Version 0.9 reuses local categories and recovery records from 0.7 and 0.8. The next review can collect folders left behind by 0.7. To change those categories, finish recovery first. Continue organizing and restoring with 0.9 after upgrading. With your permission your agent can carry over wishes and counts from versions 0.2 through 0.6. Your original setup stays available. [Try another Mac or recover a setup](docs/TESTING.md).

Gallery images use sample inputs and illustrate Finder icon sizes and labels. The two night skies in the six-detail grid are illustrated test images evaluated by the same local selector. The other four use repository test photos. The four extra scenes use illustrated test inputs. Screen size, scene recognition and typefaces affect the result. AFang’s private workbench, live studio and 3D desk are excluded.

## License

The original code, examples and accompanying documentation are available under the [MIT License](LICENSE). You may modify, distribute and sell them. Retain the copyright and permission notices. Third-party photos keep their own terms. [Photo credits and terms](NOTICE.md)
