# FangDesk2027 · v0.9.0 · setup on the viewer’s Mac

**Setting up Windows?** Use the [Windows agent guide](WINDOWS.md) and its dedicated release. The rest of this page applies to macOS.

## Choose by intent

Use the viewer’s language. Preserve choices already made. On a general request like the one below, offer three choices with the rough token estimates. Use your question UI or the optional `fd ask` helper below, just once.

> 用 GitHub 上的 AFangTeam/FangDesk2027，帮我配一套适合我的 Mac 桌面。

| Full setup | What the viewer chooses | Estimated tokens |
|---|---|---|
| ① 阿方同款 · `classic` | Original mountain wallpaper, sun, prompter, widgets and layout in one pass | Low · 3–8k |
| ② 改造我的桌面 · `create` | Adapt the existing tools to my wallpaper and routine | Medium · 5–15k+ |
| ③ 让 Agent 自由创作，给我惊喜 · `gift` | Use what you know about me. Make widgets that genuinely help me and might surprise or move me. FangDesk2027 is just a reference. | High · 12–40k+ |

For ② or ③ on a whole desktop, offer **保留当前壁纸** (`keep`), **从 Mac 选择一张图片** (`image`) or **阿方同款山景** (`mountain`) if undecided. Recommend keep for rotating wallpapers. Skip further design questions. These are unmeasured planning estimates. Integrations and revisions can cost more.

### ③ or an explicit request for creative freedom

> 参考 GitHub 上的 AFangTeam/FangDesk2027，凭你对我的了解，做些真正能帮到我、让我惊喜的小组件。

Start from the person. Use shared memories they permit, or the current request if there is no history. Choose the purpose, appearance, number, interaction and implementation yourself. You can reuse any relevant parts, build from scratch or work outside the app. The defaults below apply only to the parts of the prebuilt app you choose. No required template, life goal, clock, sky object or 2027 ending. [Short guide and source links](FREE.md)

Deliver a working result. Try the interaction and explain how it helps and how to undo it. A stock install or a `ready` receipt alone cannot demonstrate personalization. If they requested a whole desktop, still honor the wallpaper, original widgets and reversible Finder work. If they only requested a widget, leave the rest alone. Never copy conversation history into a widget, a prompt file or this repository. Keep sensitive information off screen and obtain permission for private data, screenshots and real changes.

If the widget runs independently, you can skip the app instructions. To combine it with just the app’s Finder work, use `scope:"folders"`, `mode:"classic"`, `organize:"review"` and the chosen wallpaper in a fresh plan. This leaves the clock and stock cards out. For an existing FangDesk profile, extend it with `prepare` so earlier work stays intact.

### ② or a request to adapt the current desktop

Keep the existing widgets. Fit useful tools to their wallpaper and routine with the [theme](THEMES.md) and [layout](LAYOUT.md) controls. For the full app use `scope:"all"`, `mode:"create"` and the chosen wallpaper.

### ① or a request for AFang’s complete setup

> 用 GitHub 上的 AFangTeam/FangDesk2027，帮我配好阿方同款 Mac 桌面。

This request already selects the complete classic setup. Use `scope:"all"`, `mode:"classic"`, `wallpaper:"mountain"`, `workspace:"merge"` and `organize:"review"`. Skip the style and wallpaper questions. Keep the local file review and macOS permissions under the viewer’s control.

### Requests for a video chapter

Each chapter adds only its scope. `folders` uses `classic` for 3–5 real Finder folders. `widgets` uses `create` for the video’s tool and life goal. `surprise` uses `gift` for the wallpaper interaction and focus finale. The third **chapter** is independent of the third **setup choice**. The app shares 2027 goals across the last two chapters.

## When using the prebuilt app

Use a local agent with file and command access in a macOS 14+ GUI session. The app works offline without model tokens. It needs no Xcode, clone, package manager or administrator access. Tell the viewer it is ad hoc signed and lacks Apple notarization. Stop at system dialogs or failed integrity checks. Never remove quarantine, change system settings directly, scan private directories or grant permissions.

The helpers download `FangDesk-0.9.0-macOS.zip` for v0.9.0. Optional preset cards are also fetched by name and checked against their pinned digests. The app is `~/Applications/FangDesk 0.9.app`. Keep the existing `~/Library/Application Support/FangDesk/Series7/` directory and its recovery journal.

## Fetch only the helpers

Run in one fresh shell. Keep the printed working directory private for later steps. Use `umask 077` in each new shell. Check all three pinned hashes first.

```sh
set -eu
umask 077
work=$(mktemp -d "${TMPDIR:-/tmp}/FangDeskSetup.XXXXXXXX")
src=https://raw.githubusercontent.com/AFangTeam/FangDesk2027/d1834befe4639729a911e6d1712f6b555e8cae7e
cd "$work"
mkdir scripts
for name in setup.zsh plan.js choose.js; do
  /usr/bin/curl -q -fsSL --proto '=https' --proto-redir '=https' --max-time 60 --retry 3 \
    "$src/scripts/$name" -o "scripts/$name"
done
/usr/bin/shasum -a 256 -c - <<'SUMS'
3ac3ace9831f655b50f5db8a70b9c571fa100148c90eb89592b8f01675962773  scripts/setup.zsh
8bd207b222b12dbf614364cae95fe5d0b4075d4384e6a2f94e36082a45ff7789  scripts/plan.js
886c62c70f73deb795e716c83f139c14c238fa123c20b2379aecc9347d92a70b  scripts/choose.js
SUMS
pwd
/bin/zsh -f scripts/setup.zsh summary
```

In this directory `fd` below means `/bin/zsh -f scripts/setup.zsh`. Summary omits personal text. Read `fd catalog` for a compact list of roles, sizes, tools, fill choices, center actions and marks. This command does not look at desktop contents. Preserve settled choices and original filenames on subsequent chapters.

## Interview helper and desktop review

For an undecided viewer, `fd ask zh all > answers.json` implements the choices above (or use `en` or a chapter name). Skip it if you used your own UI. Stop on cancellation or `cancelled:true`. A full third choice returns a short, fixed `agentBrief` for you to read. It contains no history. Follow the creative intent before choosing tools. The helpers discard this field when building the app profile. A draft’s `agentNote` reminds you to test your creation separately.

Default to `workspace:"merge"` on this regular desktop. Run `fd inspect > geometry.json` locally for visible widget rectangles, without screenshots. Existing widgets stay put. The app remeasures the target desktop. Where the viewer has already identified a tool, omit the duplicate with `"layout":{"omit":["calendar"]}`, for example. No screenshots by default. Read [LAYOUT.md](LAYOUT.md) for optional authorized crops, explicit reorganization or a new regular Space. Request a new Space only if the viewer asks for one. All Spaces share Desktop files.

Tell the viewer in advance that the app will show real moves and any wallpaper change in one local checklist. The app classifies by local names, types and a limited first-level extension sample in ambiguous directories. Eligible top-level folders and files start checked. Moving changes paths, may sync via iCloud and may break project references. They can uncheck items, exclude folders and possible assets, adjust a destination or cancel. Desktop pictures are off by default. In that same review the viewer can request a preview of up to five pictures from checked files and the first level of checked folders. They select individual photos and confirm once. Never open the preview or pick pictures for them. Never confirm on their behalf. Do not list filenames or use shell commands to move files yourself. Desktop access and Finder automation prompts belong to the viewer. A minimal classic answer follows.

```json
{"scope":"all","mode":"classic","wallpaper":"mountain","workspace":"merge",
 "organize":"review","categoryNames":{"images":"街拍底片","projects":"在做的项目","documents":"文稿与参考"},
 "words":["表达","好奇","呼吸","出发"]}
```

## Configure the app features you chose

- For `all` and `folders` use `organize:"review"`. Aim for **only 3–5 real directories**, centered toward the bottom. Use this person’s words. Leave out `folders` for the host to choose the count and merge related types locally. Supply `categoryNames` for likely roles based on permitted context. If a workflow is already clear, give [3–5 explicit categories](TOOLKIT.md) instead, with matching groups, keywords or extensions. No `shortcut`. Existing recovery records keep their physical categories until restored.
- For `widgets` or `all`, choose relevant built-ins (`tools`), custom `cards` or both. `fill` is a ranked optional list for free space. Include `photo` in either list to try the viewer’s own work. Omit duplicates via `layout.omit`. Never put example photos in the installed profile. The host skips empty albums. Use `fill:[]` if the viewer wants open space. [Tools and examples](TOOLKIT.md)
- In create mode adapt existing tools to the wallpaper and routine with [theme defaults](THEMES.md). You can add [local HTML tools](AUTHORING.md) or connect a [local project](PROJECTS.md) with permission. For an isolated personal widget see the [card-only plan](../Example/CallHome.json). Aim for balanced occupied rails including existing widgets. Leave space for the picture.
- For the [clock chapter](SKY.md), keep one centered time display. Let the app place the interaction **in the picture**. Start with `motif:"auto"` and one useful action. If a personal detail would work better, draw your own `skyLines` with `motif:"ink"` or `"trace"`. Avoid a rectangular card or a second clock around it. The host places the artwork independently where the picture allows. Classic keeps the calibrated sun. Use three realistic goals at zero and four different words of 1–4 characters from permitted context. With limited history use neutral starters.
- For a quick personalized result, use [card templates](CARDS.md) directly in `cards`. Pick one only if it fits. For example, `{"template":"Letter","data":{"title":"等你忙完了","lines":["留一点黄昏给自己。"]}}` becomes `Letter.html`. Add `action:"card"` and `target:"Letter.html"` for a linked full setup. [Complete example](../Example/PaperPlane.json). Writing a new card is equally welcome. Avoid asking for details just to use a template.

## Prepare, install, check

1. Use `fd fresh answers.json draft` for a new full design or `fd prepare answers.json draft` for a new chapter. For `image` let the viewer pick a JPG, PNG, HEIC or WebP (≤12 MiB, ≤48 MP) or pass their chosen file after `draft`. The helper fills template cards automatically. Add other declared HTML under `draft/Widgets` or a `Theme.json` at the draft root. Only on request, import goals from a previous series after a fresh start with `fd retain-goals 0.6 draft`, `fd retain-goals 0.4 draft` or the same for 0.2, 0.3 or 0.5. Run `fd validate draft`.
2. Quit earlier FangDesk instances normally. Version 0.9 shares the local journal and profiles with 0.7 and 0.8. Use 0.9 for recovery after upgrading. To collect folders missed on 0.7 without losing a personalized setup, prepare a `folders` chapter with the prior wallpaper. For a full redesign use `fresh`. Then run `fd install draft`. Keep the previous UUID. Run `fd start` on the intended desktop. Stay there for the review. On macOS prompts let the viewer decide. Never bypass quarantine, change Finder settings, enable UI automation or grant permissions.
3. Read `fd status` even on a nonzero exit. `loading` and `applying` are temporary. `review` awaits the local viewer. `away` means return to this Space. Optional `choose-desktop`, `rearrange` and `preview` have their own controls. If `attention`, check `layout.issues` and `nativeDesktop`. Use `fd layout` to fix only FangDesk’s cards. If `folderDetail=finder-access-or-positions`, no new moves or picture write began. Tell the viewer to check Finder permission or icon visibility, then retry from the menu. Report when sorting, permission or a crowded desktop prevented placement. A partial file move must not be repeated without another local review.
4. Require `status=ready`, `desktopReady=true`, `visualReady=true`, `workspace=single-space`, `layout.overlapCount=0`, `layout.fullScreenDesktopLayer=false` and the requested chapters. For folders require `folderState=positioned`, `folderShortcuts=0`, `nativeDesktop.onlyCategories=true`, `folderCount=targetFolders` within 3–5, `remaining=0`, `remainingFolders=0`, `otherIcons=0`, `iconsApplied=true`, `positionsVerified=true` and `moved=selected`. Report `moved` for this batch separately from cumulative `recorded` and `groupedFolders`. For leftover items, refer to the private local list and report counts only. A negative count means unknown. If zero were selected, say no files moved. Confirm `nativeDesktop.wallpaper` is `applied` for an actual change or `kept` for requested keep. With the clock require `clockCentered=true`, `elementVisible=true` and the chosen action. Inspect `annualVisible`, `omitted`, `visibleCards`, `failedCards` and `noRoom`. Check `supplements`, `albumVisible`, `albumCount`, `albumUnavailable` and `albumSource` (`desktop`, `manual`, `theme`, `none`). Mention omissions and fallbacks. Receipts cannot prove a real click.
5. For personal wallpapers check `artwork.mode`, `artwork.visible` and `skyAdjusted` at rest. The picture can override an unsuitable shape. For independent artwork verify `backplate=false`, `pointerPassThrough=true` and that the small `hit` fits inside `frame`. Explain where to tap and what happens. Never claim a fallback glint is a custom drawing. No need to keep changing motifs or ask another design question.
6. Report the counts, one useful interaction and recovery. **Quit retains files and wallpaper**. From the original desktop the viewer can select **还原原桌面并退出…**. On an explicit undo request, `fd restore` opens the local confirmation even after quitting. Unchanged loose files and original folders return only when names are free. New contents inside an old folder travel with it. New files directly in a category stay there. Keep local recovery records. `fd layout undo` only undoes positioning. For later design changes use `fd sky glint` when available or `fd style draft` for a preview. To switch profiles quit, run `fd activate PREVIOUS_UUID` and `fd start`. See [TESTING.md](TESTING.md).
