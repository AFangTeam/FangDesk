# Design for this person

Use [AGENT_START.md](AGENT_START.md) for setup. Start from one friction point and one thing they wish they did more often. A ten-second action they will repeat beats a dashboard of things they already know. Reuse a FangDesk control if it does the job. Acknowledge what you remembered without printing private history. With no prior context, ask for one small detail.

**Spend tokens on the decision.** Which moment? What can a click change? How does the viewer know it worked? What would feel like encouragement on a difficult day? Let the host handle the layout, time, theme, storage and reveal. Reuse one template, change the interaction, then test it. A repriced or relabeled static demo does not count as a new tool.

## One answer file

Use `scope`, `mode`, `wallpaper` and, when appropriate, `organize` from the interview. `prepare` supplies version 2 and the chapter list. Keep existing chapters. Use a new, separate profile to replace an entire design. For a full plan see [co-design](../Example/Creative.json) or [agent surprise](../Example/Surprise.json). The names, wishes and personal stories there are fictional. Only read the relevant example.

### 1 · Finding a file

Four real directories share a shelf near 79% screen height. On the reference 1920 × 1080 desktop their centers are (690,848), (870,848), (1050,848) and (1230,848) in points. Positions respond to the usable screen and Dock. Avoid changing Finder settings.

Each folder has a 1–16 character `name` using letters, numbers, internal spaces, underscores or hyphens. Choose short names that tell the viewer where to look. A `symbol` string can name an available system symbol. Omit it for the original clapperboard, box, paper plane and book. Keep those drawings with the mountain preset. Use `extensions` and `keywords` only for exceptions. An example is `{"name":"课程","extensions":["pdf"],"keywords":["讲义","作业"]}`. Keep names unchanged once the viewer has confirmed moves. The organizer will refuse a conflicting set.

### 2 · A useful click and a goal beyond work

```json
{"scope":"widgets","mode":"create","wallpaper":"keep",
 "goals":[{"title":"写随笔","count":0,"target":12},{"title":"散步","count":0,"target":50},{"title":"看海","count":0,"target":2}],
 "tools":["hour"],"cards":[{"file":"Rest.html","size":"1x1"}]}
```

Three distinct goals, titles ≤20 characters (shorter than eight reads best), integer target 1–99999, count from zero to target. Put the most meaningful one first. Include at least one life goal. Use truthful counts. This interactive wish card is supplied by the host. The optional `year` card tracks elapsed time separately.

Select any of `hour`, `calendar`, `year`, `photo` as `tools`. Use `[]` to show only goals and new HTML. Creative widgets need at least one tool or card. Default to a single useful counterpart to the wish card, then add at most one or two if justified. Preserve negative space. The host balances left and right, keeps the center and shelf clear and tries to avoid visible system widgets. Optional `side` is `auto`, `left` or `right`. No pixel coordinates for cards.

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
{"scope":"surprise","mode":"gift","wallpaper":"keep","motif":"kite",
 "caption":"去看海","action":"reflection","rehearse":false,
 "words":["海风","留白","出发","再见"],"message":"下次写满日程前，先给海边留一个下午。"}
```

Keep existing goals. When starting here, add three real goals as above. A specific detail only this person recognizes works better than a slogan. Four words of 1–4 characters each and a 1–28 character message accompany a 12-second reveal. The envelope or menu opens the letter separately. Pick **one** daily action for the object itself.

| `action` | Primary click |
|---|---|
| `focus` | Start a focus session. `minutes` may be 5, 15, 25, 45, 60 or 90. |
| `plan` | Open the next-hour planner. Requires `hour`. |
| `progress` | Add one to goal one. The wish card offers undo. |
| `reflection` | Write a short note or revisit the last 30. |
| `unfold` | Open the personal New Year reveal. |
| `card` | Send a local event to `target`, the exact filename of a visible card. |

For `card`, use `window.addEventListener('fangdeskactivate', e => { e.preventDefault(); toggleBreak() })`. It cannot authorize a project action. Use `rehearse:true` for people who actually rehearse text.

Prefer `motif:"auto"` for wallpaper-aware placement. Other values are `sun`, `moon`, `kite`, `lantern`, `constellation` and `drawing`. Match the scene. A tiny paper plane can keep tomorrow’s note, a kite can start a break, a constellation can mark a completed walk. For `drawing` add 1–16 polylines of 2–60 [x,y] points on a 0–100 square. See [the example](../Example/Surprise.json). Optional `caption` ≤16 characters, `colors` two hex colors in `#RRGGBB`, `placement` normalized from top left with x 0.33–0.67 and y 0.30–0.48. The original mountain sun aligns itself when placement is omitted.
