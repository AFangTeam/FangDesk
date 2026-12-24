# Authoring for the prebuilt app

For an open-ended request, start with [creative freedom](FREE.md). This page describes the optional v0.9 app interface. Choose the parts you need. A personal widget can also run independently.

For a single card on a clean profile, see [CallHome.json](../Example/CallHome.json) and [CallHome.html](../Example/CallHome.html). With the [verified helpers](AGENT_START.md) and those two example files in your working directory, try the following local dry run. It installs nothing.

```sh
/bin/zsh -f scripts/setup.zsh fresh CallHome.json call-draft
cp CallHome.html call-draft/Widgets/
/bin/zsh -f scripts/setup.zsh validate call-draft
```

Expect `gift keep 1 widgets`. To add your own card to an existing profile, use `prepare` with just the new card, `scope:"widgets"` and the existing wallpaper. Leave out `tools`, `fill` and `layout` to preserve prior settings. Follow the setup guide to validate, install, verify and switch back.

## One answer file

Keep the separate workspace policy and [protected regions](LAYOUT.md). Use `scope`, `mode`, `wallpaper` and, when appropriate, `organize` from the interview. `prepare` supplies version 2 and the chapter list. Keep existing chapters. Use a new, separate profile to replace an entire design. For a full plan see [native controls](../Example/Tailored.json), [an HTML variation](../Example/Creative.json) or [an original design](../Example/Surprise.json). The names, wishes and personal stories there are fictional. Only read the relevant example.

### 1 · Finding a file

Use `"organize":"review"`. For a personalized default, give `categoryNames` in the choices and omit `folders`. A [complete sample](../Example/Adaptive.json) combines words from a fictional editor with the on-device mix. The Mac chooses **3–5 real Finder directories** and matches their icons to the wallpaper. Alternatively supply [three explicit groups](../Example/Writer.json) or [five](../Example/Photographer.json). See the [toolkit](TOOLKIT.md) for keys and precedence. Keep names between 1 and 16 characters, with letters, digits, internal spaces, underscores or hyphens. An optional `symbol` names a system symbol.

The viewer checks a single local list of whole top-level directories and loose files. Only the viewer confirms moves and a wallpaper change. Existing folders move intact, including nested content. Consider project dependencies before moving. A name conflict gets an unused label before review. The active recovery journal takes precedence over another profile’s rules. Select **整理新增文件与文件夹…** for a later batch. No background watcher moves files.

FangDesk2027 reads icon sizes and label direction, respects other windows and Finder icons, and can split a wide row in two. Do not change Finder or Space settings. Never supply `shortcut`, create a folder overlay or run a shell move.

### 2 · Widgets with or without the annual card

A [template card](CARDS.md) needs only a name, local data and optional side. The helper supplies the HTML, filename and size. For original HTML, give `file` and `size` as below and add the file in `Widgets/`. You may mix the two forms.

```json
{"scope":"widgets","mode":"create","wallpaper":"keep",
 "goals":[{"title":"写随笔","count":0,"target":12},{"title":"散步","count":0,"target":50},{"title":"看海","count":0,"target":2}],
 "tools":["hour"],"cards":[{"file":"Rest.html","size":"1x1"}]}
```

The built-in wish card uses three distinct goals with titles ≤20 characters, integer targets of 1–99999 and truthful counts from zero to target. If shown, lead with the most meaningful goal. The helper supplies starter data when omitted. To hide the card use `"layout":{"omit":["wishes"]}` without a linked `progress` action. The optional `year` card tracks elapsed time separately.

Use `fd catalog` for built-in `tools` and sizes. For HTML without stock tools or automatic fillers choose `"tools":[],"fill":[]`. The app’s custom widget chapter accepts built-ins, HTML or both and requires at least one tool or card. The host balances left and right, keeping the center and real folders clear on the selected desktop. The [theme interface](THEMES.md) can adapt native controls. Optional `side` is `auto`, `left` or `right`. For specific positions use [layout hints](LAYOUT.md).

| FangDesk2027 key | Actual window in points | Working example |
|---|---|---|
| `1x1` | 164 × 164 | [Look away for 20 seconds](../Example/Rest.html) |
| `2x1` | 344 × 164 | [One-tap reading log](../Example/Reading.html) |
| `4x4` | 344 × 344 | [Progress from a local project](../Example/Project.html) |

<p><img src="rest.png" width="164" alt="Small timer card"> <img src="reading.png" width="344" alt="Medium reading card"></p>
<p><img src="project.png" width="344" alt="Large writing project card"></p>

These are project labels for three Mac-style footprints with 16 pt gutters. The host displays desktop panels outside WidgetKit. Match filenames exactly in `draft/Widgets`. Up to eight UTF-8 files, 512 KiB each, short ASCII letters, digits, underscore or hyphen plus `.html`. Additional files cannot create more screen space. `prepare` preserves existing cards by filename. Keep the same name for a revision, choose a new one for unrelated state.

Use inline HTML, CSS, SVG and JavaScript. Native type, one legible number or verb, one clear action, 16–22 pt insets, no scrolling or decorative filler. Use `var(--fd-paper)`, `--fd-wash`, `--fd-ink`, `--fd-accent`, `--fd-light` and `--fd-shade`. Respect reduced motion. The host supplies theme updates, a 22 pt corner mask and a nonpersistent WebKit view. External scripts, network fetch, navigation, file drops, arbitrary code execution through the host and frames are unavailable. Inline data images work. Use trusted code only.

`await FangDesk.load()` returns JSON or `null`. `await FangDesk.save(value)` persists ≤16 KiB of JSON per filename. Handle rejects without showing false success. Use `textContent` for dynamic data. Test the empty case, click, undo and reopen. For an authorized existing project read [PROJECTS.md](PROJECTS.md).

### 3 · The optional wallpaper chapter

```json
{"scope":"surprise","mode":"gift","wallpaper":"keep","motif":"auto",
 "action":"reflection","rehearse":false,
 "words":["海风","留白","出发","再见"]}
```

Keep existing goals. When starting here use three goals from permitted context or the neutral starters. Use permitted context to distill four distinct words of 1–4 characters each. Normal focus completion always shows 2027 and these words directly for about ten seconds. Early exit skips this. A separate 1–28 character message is optional unless using `unfold`. It is for the envelope or menu preview only. Omit it by default. Pick **one** daily action for the object itself.

| `action` | Primary click |
|---|---|
| `focus` | Start a focus session. `minutes` may be 5, 15, 25, 45, 60 or 90. |
| `plan` | Open the next-hour planner. Requires `hour`. |
| `progress` | Add one to goal one. The wish card offers undo. |
| `reflection` | Write a short note or revisit the last 30. The `resume` card shows the latest note. |
| `habit` | Check today’s habit or undo the check. |
| `water` | Log a cup. The card’s menu can subtract one. |
| `rest` | Start or end a 60-second break. |
| `unfold` | Open the personal New Year reveal. |
| `card` | Send a local event to `target`, the exact filename of a visible card. |

For `card`, use `window.addEventListener('fangdeskactivate', e => { e.preventDefault(); toggleBreak() })`. It cannot authorize a project action. Use `rehearse:true` for people who actually rehearse text. Even when the primary click does something else, the menu can start a focus session. Use `fd reload` after revising an installed HTML file in place with approval. Match the requested ID to `cardReload` in `fd status` and check the visible count and failures after loading. A new card needs a prepared profile.

Keep the clock centered. Start with `"motif":"auto"` or draw a [custom shape](SKY.md) using `skyLines` in the initial answers. For a later switch, pick a live `skyChoices` item. Retain the action when the wallpaper changes. Artwork belongs directly on a compatible area of the picture. Avoid absolute coordinates, second clocks and stickers. [Example](../Example/Surprise.json)
