# FangDesk

Click the sun to focus. Drop a draft on it to rehearse. Or let your agent turn a detail in your own wallpaper into a tool you’ll use tomorrow.

[简体中文](README.zh-CN.md) · [Cross-Mac test build](https://github.com/AFangTeam/FangDesk/releases/latest) · [Four prompts in Chinese](docs/PROMPTS.zh-CN.md) · [Test on another Mac](docs/TESTING.md)

![FangDesk with the sun on a mountain ridge, a row of four illustrated folders and a personal 2027 plan](docs/fangdesk.jpg)

## Give your agent one sentence

Use an agent that can read GitHub and operate **your Mac**. FangDesk requires macOS 14 or later. The prebuilt host includes Apple silicon and Intel binaries. Viewer setup uses macOS tools and needs no Xcode, Command Line Tools, Git, Python or Node installation. Once configured, the desktop runs without the agent. The app interface is primarily in Chinese.

```text
Use AFangTeam’s FangDesk on GitHub to set up my 2027 Mac desktop in one go, first asking whether I want AFang’s setup, co-design or a surprise, then whether to keep my wallpaper.
```

The first answer decides how much the agent invents. Every full route covers folders, useful widgets, a 2027 wish card and an interactive object. Next, choose your existing wallpaper or AFang’s mountains, then decide whether to review file sorting now or later.

| Your choice | What your agent makes | Illustrative setup budget |
|---|---|---|
| AFang’s setup | Original layout and interactions with your folder names and goals | Low · ~3–8k tokens |
| Co-design | One practical tool and an interaction based on a need you choose | Medium · ~8–30k+ |
| Surprise me | Tools and a personal New Year reveal based on your routines and wallpaper | High · ~12–40k+ |

These ranges are unmeasured planning estimates. Actual use varies by model, context, integrations and revisions. Give your agent a budget if you have one. The host itself uses no model tokens in daily operation. Connected projects may have their own costs.

**First open is your decision.** This test build is ad hoc signed and has no Apple notarization. macOS may block it. Review [Apple’s guidance](https://support.apple.com/en-us/102445) and keep security protections in place. The installer checks the ZIP checksum and app integrity. It leaves normal first-open checks intact. Calendar, Desktop and Finder permissions depend on the features you choose.

**For setup agents** · Start with [the short setup guide](docs/AGENT_START.md). It maps the four prompts to the same interview and prebuilt host. No repository scan or local build is needed.

## Or build it one chapter at a time

Each prompt works independently. Send them in order to extend an existing profile.

### 1 · Find things again

```text
Use AFangTeam’s FangDesk on GitHub to group loose desktop files into four folders I can find again, match the icons to my wallpaper and wait for my confirmation before moving anything.
```

With permission, the agent can get a count of loose files by type. A private checklist on the Mac shows each eligible file and destination. Confirm the selection to create four real Finder folders in the lower center. Deselect all to create just the folders. Choose Later to leave the desktop untouched. The app uses the mountain artwork or derives a palette from a readable wallpaper. Finder sorting, Stacks and permissions may affect placement. FangDesk checks the resulting positions and leaves system sorting alone.

**Moving files changes paths and may sync through iCloud.** Deselect linked project assets. Existing destinations are never overwritten. The recovery menu tries to return unchanged files from the original folder set. New content, changed files and the folders stay in place.

### 2 · Make a useful click

```text
Use AFangTeam’s FangDesk on GitHub to design Mac widgets for one daily chore I could simplify and one habit I want to keep next year, asking a short question if you need context.
```

![A kite brings up a 20-second break alongside a reading log, a next-hour planner and personal goals](docs/creative.jpg)

The host arranges desktop panels on two sides and leaves room in the middle. A single companion to the wish card may be enough. An agent can reuse native controls or author a small offline HTML widget. FangDesk sizes 1×1, 2×1 and 4×4 correspond to 164×164, 344×164 and 344×344 points. These are application panels outside WidgetKit.

A viewer-approved adapter can show progress from an existing local project. A physical click and confirmation can request one named action. The example waits for a reply and checks the updated state before reporting success. No external project is required.

### 3 · Hide a New Year surprise

```text
Use AFangTeam’s FangDesk on GitHub to turn a small wish you remember or ask me about into a useful detail in my wallpaper that encourages me into 2027 when I click it.
```

![An interactive paper plane above the mountains, with two balanced side cards](docs/gift.jpg)

A small paper plane keeps a note for tomorrow. Open the envelope to reveal a message about a day off and a train ride you’ve been meaning to take.

![The personal message appears at the end of the New Year animation](docs/letter.jpg)

The host looks for open space near the upper center of a readable wallpaper, scoring contrast, faces and prominent subjects locally. With permission, the agent can get up to four landscape hints without receiving the image. For inaccessible or dynamic wallpapers, a fallback is available. The mountain layer disappears on quit. Both choices preserve system wallpaper settings.

## Keep control

- The sunrise menu lets you switch the temporary layer, preview the reveal, reload cards, review files, recolor the folders or quit. Right-click the wish card to edit or undo.
- The 0.3 series uses a separate app path and profile directory. Quit an earlier version before setting up this one. Switching profiles restores a design. File recovery is a separate operation.
- Gallery images are AppKit and WebKit renders with sample data and bundled photos. Folder icons are composited at their target positions. Screen size, other widgets and Finder settings affect the result.
- AFang’s private workbench, live studio view and 3D desk are excluded. The source and test build are available for evaluation. No separate open-source license has been selected.

[Widget and interaction design](docs/AUTHORING.md) · [Local project adapters](docs/PROJECTS.md) · [Testing and recovery](docs/TESTING.md) · [Credits and terms](NOTICE.md)
