# Design for this person

Use [AGENT_START.md](AGENT_START.md) for setup. Start from one friction point and one thing they wish they did more often. A ten-second action they will repeat beats a dashboard of things they already know. Reuse a FangDesk control if it does the job. Acknowledge what you remembered without printing private history. With no prior context, choose sensible neutral defaults and skip further design questions.

**Spend tokens on the decision.** Which moment? What can a click change? How does the viewer know it worked? What would feel like encouragement on a difficult day? Let the host handle the layout, time, theme, storage and reveal. Reuse one template, change the interaction, then test it. A repriced or relabeled static demo does not count as a new tool.

## One answer file

Keep the separate workspace policy and [protected regions](LAYOUT.md). Use `scope`, `mode`, `wallpaper` and, when appropriate, `organize` from the interview. `prepare` supplies version 2 and the chapter list. Keep existing chapters. Use a new, separate profile to replace an entire design. For a full plan see [native controls](../Example/Tailored.json), [an HTML variation](../Example/Creative.json) or [an original design](../Example/Surprise.json). The names, wishes and personal stories there are fictional. Only read the relevant example.

### 1 · Finding a file

Use `"organize":"review"`. Each category becomes a real directory on the user’s Desktop. The four centers on an unobstructed 1920 × 1080 screen normally start at x = 690, 870, 1050 and 1230, y = 848. Positioning reads Finder icon size and label direction, avoids existing windows and Finder items, and tries two rows when a single row cannot fit. Do not change Finder or Space settings. Do not send `shortcut` fields. Directory aliases and fake folder windows are unsupported.

The app previews eligible ordinary top-level files locally. Only the viewer confirms moves and any system picture change. Existing directories remain untouched even when a name matches. A new category receives a visible suffix before review. Existing recovery records keep the four physical directories stable across visual profiles. The menu’s **整理新增文件…** reviews new files in a later batch. Nothing moves continuously.

The four fallback groups are video/audio, project files/archives, pictures and everything else, in that order. Keywords have priority over per-category extension rules, which have priority over fallback groups. If a name changes the group’s meaning, supply matching extensions and keywords. Only use previously permitted information. Use short, distinct names for Finder labels.

Each folder has a 1–16 character `name` using letters, numbers, internal spaces, underscores or hyphens. Choose short names that tell the viewer where to look. A `symbol` string can name an available system symbol. Omit it for the original clapperboard, box, paper plane and book. Keep those drawings with the mountain preset. Use `extensions` and `keywords` only for exceptions. An example is `{"name":"课程","extensions":["pdf"],"keywords":["讲义","作业"]}`. Keep names unchanged once the viewer has confirmed moves. The active journal takes precedence until the viewer finishes recovery.

### 2 · A useful click and a goal beyond work

```json
{"scope":"widgets","mode":"create","wallpaper":"keep",
 "goals":[{"title":"写随笔","count":0,"target":12},{"title":"散步","count":0,"target":50},{"title":"看海","count":0,"target":2}],
 "tools":["hour"],"cards":[{"file":"Rest.html","size":"1x1"}]}
```

Three distinct goals, titles ≤20 characters (shorter than eight reads best), integer target 1–99999, count from zero to target. Put the most meaningful one first. Include at least one life goal. Use truthful counts. This interactive wish card is supplied by the host. The optional `year` card tracks elapsed time separately.

Select any of `hour`, `calendar`, `year`, `photo` as `tools`. Use `[]` to show only goals and new HTML. Creative widgets need at least one tool or card. Default to a single useful counterpart to the wish card, then add at most one or two if justified. Preserve negative space. The host balances left and right, keeping the center and real folders clear on the selected desktop. Use [the built-in theme interface](THEMES.md) to adapt native controls before considering new HTML. Optional `side` is `auto`, `left` or `right`. For specific positions use [layout hints](LAYOUT.md).

| FangDesk key | Actual window in points | Working example |
|---|---|---|
| `1x1` | 164 × 164 | [Look away for 20 seconds](../Example/Rest.html) |
| `2x1` | 344 × 164 | [One-tap reading log](../Example/Reading.html) |
| `4x4` | 344 × 344 | [Progress from a local project](../Example/Project.html) |

<p><img src="rest.png" width="164" alt="Small timer card"> <img src="reading.png" width="344" alt="Medium reading card"></p>
<p><img src="project.png" width="344" alt="Large writing project card"></p>

These are project labels for three Mac-style footprints with 16 pt gutters. The host displays desktop panels outside WidgetKit. Match filenames exactly in `draft/Widgets`. Up to eight UTF-8 files, 512 KiB each, short ASCII letters, digits, underscore or hyphen plus `.html`. Additional files cannot create more screen space. `prepare` preserves existing cards by filename. Keep the same name for a revision, choose a new one for unrelated state.

Use inline HTML, CSS, SVG and JavaScript. Native type, one legible number or verb, one clear action, 16–22 pt insets, no scrolling or decorative filler. Use `var(--fd-paper)`, `--fd-wash`, `--fd-ink`, `--fd-accent`, `--fd-light` and `--fd-shade`. Respect reduced motion. The host supplies theme updates, a 22 pt corner mask and a nonpersistent WebKit view. External scripts, network fetch, navigation, file drops, arbitrary code execution through the host and frames are unavailable. Inline data images work. Use trusted code only.

`await FangDesk.load()` returns JSON or `null`. `await FangDesk.save(value)` persists ≤16 KiB of JSON per filename. Handle rejects without showing false success. Use `textContent` for dynamic data. Test the empty case, click, undo and reopen. For an authorized existing project read [PROJECTS.md](PROJECTS.md).

### 3 · Something worth opening tomorrow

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
| `reflection` | Write a short note or revisit the last 30. |
| `unfold` | Open the personal New Year reveal. |
| `card` | Send a local event to `target`, the exact filename of a visible card. |

For `card`, use `window.addEventListener('fangdeskactivate', e => { e.preventDefault(); toggleBreak() })`. It cannot authorize a project action. Use `rehearse:true` for people who actually rehearse text. Even when the primary click does something else, the menu can start a focus session. Use `fd reload` after revising an installed HTML file in place with approval. Match the requested ID to `cardReload` in `fd status` and check the visible count and failures after loading. A new card needs a prepared profile.

Follow the [shared composition rules](SKY.md). Leave the clock centered and use `"motif":"auto"`. Select a different mark only from the local `skyChoices`. For a viewer who swims, `ripple` can count a swim. For someone who journals the same ripple could open a note. Preserve the behavior when the wallpaper changes. No second clock, coordinates, sticker, drawing, caption or bright clock palette. [Example](../Example/Surprise.json)
