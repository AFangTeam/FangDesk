# FangDesk

Click the sun to focus. Open a small envelope to see what your agent made for 2027. FangDesk brings an interactive clock and personal widgets to your Mac desktop.

[简体中文](README.zh-CN.md) · [Test release](https://github.com/AFangTeam/FangDesk/releases/latest) · [Testing on another Mac](docs/TESTING.md)

![FangDesk render with the sun sitting on a mountain ridge, a calendar, next hour, album, goals and yearly progress](docs/fangdesk.jpg)

## Give your agent one sentence

Copy this into an agent that can read GitHub and run commands on **your Mac**.

```text
Please follow https://github.com/AFangTeam/FangDesk and guide me through choosing and setting up my Mac desktop.
```

The agent asks two questions before installation. Use the same prompt for every route. **No Xcode, Git or separate runtime is needed for viewer setup.** This test release requires a local agent for initial configuration. The app runs on its own afterward.

| What would you like? | What you get | Example setup budget |
|---|---|---|
| AFang's setup | Original mountain scene and interactive sun with editable goals and sample photos | Low · ~3–8k tokens |
| A new widget | One HTML card that solves an everyday problem you describe | Medium · ~8–30k+ |
| A New Year surprise | A drawing, four words and a private note inspired by a memory you choose | High · ~12–40k+ |

These are planning examples. Usage depends on the model, context, revisions and troubleshooting. There is no measured price or maximum. Daily use of FangDesk consumes no model tokens.

**Keep your wallpaper?** Choose AFang's mountains as a temporary desktop layer or keep your current wallpaper. For a readable image, the app uses on-device scene and face detection, contrast and texture to look for space near the upper center. A moon, lantern, kite, sun or constellation can take the same role. The agent can draw a new object too. Neither option changes the system wallpaper setting.

<details>
<summary>See an example gift and a working HTML widget</summary>

A trip kept getting postponed. In this example, a paper plane sits above the viewer's own landscape. Click it to focus or open the envelope for a 12-second reveal.

![Example paper plane over an alpine landscape](docs/gift.jpg)
![2027 letter at the end of the animation](docs/letter.jpg)

The [reading card](Example/Reading.html) remembers check-ins and lets you undo the last one.

<img src="docs/reading.png" width="344" alt="Reading tracker with a check-in button and seven days">

The desktop images are app renders using the bundled sample photos. The card is a WebKit snapshot. The app interface is primarily in Chinese.

</details>

## First minute

1. Look for the sunrise icon in the menu bar. Click the object under the clock to start focus. Click again to pause or resume.
2. In the menu bar try `日落预演` or `新年预演` for a twelve-second preview. Gift users can click the envelope or `拆开新年信`. Drag a text or Markdown draft to the object to rehearse.
3. Check your custom card or change a goal. Choose `退出 FangDesk` to remove the desktop layers. Your profile stays on this Mac.

## Before testing

- **macOS 14+**, universal Apple silicon and Intel build. Tested locally on Apple silicon. Intel execution, first launch on a clean Mac, unusual display arrangements and other agents still need validation.
- This is an **ad hoc signed, unnotarized test build**. macOS may block it. Review [Apple's guidance](https://support.apple.com/en-us/102445) and decide personally. The agent must leave security settings and download protections intact.
- The native Swift app draws desktop windows and hosts local WebKit cards. They live outside the system widget gallery. The main scene targets the primary display. Available space, fonts, scaling and dynamic wallpapers can change the result. If the image cannot be read, a fallback is used. You can move the clock and reanalyze placement.
- The app works locally. Calendar access is optional. An agent may send conversation content to its own provider. Share only details you want it to use. Review generated HTML before installation. The public edition includes sample photography and omits the private workbench, studio feed and 3D desk.
- [Photo credits and software terms](NOTICE.md) · [Report a problem](https://github.com/AFangTeam/FangDesk/issues). Keep private notes, photos, paths and account information out of public reports.

<details>
<summary>Agent setup protocol</summary>

Read [AGENTS.md](AGENTS.md) and [docs/AGENT_START.md](docs/AGENT_START.md) before acting. Ask for the route with estimated token use, then the wallpaper choice. Use native choices, the bundled dialog or chat. Stop on cancel. Validate a new profile, install the pinned prebuilt release, let the viewer answer macOS prompts, then check the live receipt and one visible interaction. Never install development tools for viewers, delete an existing profile, alter Gatekeeper or send private material elsewhere.

</details>

<details>
<summary>Maintainer checks</summary>

On a development Mac with Xcode, `Tests/run.zsh` runs choice, validation, AppKit and WebKit checks in test profiles. `./build.sh release` builds the universal app. See [testing notes](docs/TESTING.md) for the difference between these checks and an independent installation.

</details>
