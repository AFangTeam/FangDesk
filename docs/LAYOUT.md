# Layout and existing Mac widgets

Use the [setup guide](AGENT_START.md) first. The `fd` shorthand is `/bin/zsh -f scripts/setup.zsh`. The agent can run all routine commands without controlling a mouse or keyboard. No widget database, Accessibility access or screenshot is needed to read visible boundaries.

## Recognize the limits of geometry

Run `fd inspect > geometry.json` and read the output file locally on the visible, ordinary main desktop **before installing**. It returns the primary display `basis` in logical points and compact arrays `native` and `other`. Each rectangle is `[x,y,width,height]` from the top left. The helper looks for visible Notification Center or WidgetKit windows near the desktop icon level. The host independently measures them at launch, on display changes, while active, and after returning to that Space. Other desktop tools count as occupied space. A minimized, hidden or differently hosted widget can be missed. Empty results are a heuristic. No titles, file contents or screenshots are collected by this probe.

The `nativeState` field distinguishes `visible`, `none-detected` and `uncertain`. Hidden entries may be cached or on another desktop. Never count or capture them. The app measures again on the intended desktop. Geometry alone cannot determine function. Default to `merge` whether or not widgets were found. No screenshot is needed. Where geometry is unavailable rely on explicit keep-clear areas or a viewer-supplied image with consent.

## Optional workspace changes

The normal interview asks only about creative freedom and, if needed, wallpaper. If the viewer requests alternatives for existing widgets, use `fd ask zh all present` or set the explicitly chosen policy directly. Do not repeat settled questions. A regular Space shares the same Desktop files.

| Workspace | What happens |
|---|---|
| `merge` — 保留并融合, recommended | Start here. The system wallpaper stays visible for `keep`. A chosen photo or mountains can replace the system picture after local confirmation. Reserve original windows and supplement missing functions. |
| `rearrange` — 重新排版 | Show the numbered before-and-after proposal before installing any visual layer. The viewer moves originals by hand and clicks 已调整，开始融合. Read actual geometry again. Computer Use is optional and requires explicit authorization for the proposed moves. Never derive permission to remove a widget from permission to move it. Each deletion needs its own confirmation. |
| `new` — 全新桌面 | Guide the viewer to [Mission Control](https://support.apple.com/guide/mac-help/mh14112/mac), +, then the new regular desktop. Click 在此桌面打开. Keep existing widgets on their original Space. Recheck the target because native widgets can appear there too. Do not use private Space APIs or simulate keystrokes. |

![Example with two numbered native widgets and a suggested move to the right](reflow.png)

The system owns the wallpaper. A transparent, click-through 1-point Space marker tracks visibility. The 3–5 lower-center folders are Finder objects. FangDesk2027 creates no folder windows. It reads Finder positions and view options to fit the group. When existing Finder icons occupy an outside edge, the card column moves inward as one unit if the central interaction still has room. Automatic sorting, Stacks or denied permissions can limit placement. Do not change those settings. The foreground focus view appears only during focus or an explicit preview. Cards belong to the selected Space. Leaving it pauses layout requests.

## Understand function with permission

For a visible original, explain that the agent may see names or events in its image. Ask permission for **only the relevant native widget crops** in this session. A workspace selection is never screenshot consent. Without permission do not run capture commands. If the viewer offers an image, use only the relevant areas. A viewer may instead describe occupied areas or functions. Continue with geometry alone if declined and flag uncertain duplicates.

Use the saved inspection from **before asking permission**. Tell the viewer the number and positions of visible widgets. After permission for **all those widgets** and only if the agent may process their contents, run `fd crops --approved crops geometry.json` in the private setup directory. The helper compares the primary display size, visible count, positions and a local fingerprint of the visible window IDs (`windowSet`). It rechecks the IDs before each crop. A partial intersection with another display is reserved for layout but prevents capture. If `windowSet` is absent or anything changes, stop. Never substitute a fresh file under the old permission. A window can update its contents without changing its ID. Use viewer-supplied crops whenever identity is in doubt. This writes one PNG per native window, numbered top to bottom then left to right. There is no full-screen capture fallback. If unavailable, stop capture and use supplied crops or reserved areas. Do not enable system permissions automatically. Never save crops in the project, profile, diagnostics or release. Discard only the transient copies you made after use. Retain roles and rectangles alone. For partial permission, use only a viewer-supplied crop.

Match by purpose. With a working calendar, omit FangDesk2027's calendar. With a music widget, avoid generating a second playback control. A diary or one-hour task may complement an agenda. Only reuse what actually exists on the target Space. If a widget changes, review the semantic choices again. New geometry is automatic. Content recognition is an agent step.

## Adjust the running layout

Use `fd layout` to read a live snapshot. The accepted `spec` can also go into `answers.json` as `layout` before installation. Keep unrelated fields when making edits. Example for a 1920 × 1080 screen with an already identified calendar and an unmeasured upper-left object.

```json
{
  "basis": [1920,1080],
  "reserved": [[16,60,344,164]],
  "omit": ["calendar"],
  "positions": {"hour":[1560,70],"wishes":[16,430]}
}
```

- `basis` is the size of the full source rectangle. For a full Retina screenshot, use its pixel dimensions and pixel coordinates together. Never use the dimensions of a single crop as the desktop size.
- `reserved` adds up to 32 bounded keep-clear rectangles. Reserve areas the probe missed. Avoid freezing detected windows into extra reservations, since these rectangles persist until changed.
- `omit` suppresses built-in side tools or configured HTML filenames. The originals and saved data stay intact. Supported keys are `calendar`, `photo`, `year`, `hour`, `wishes`, `resume`, `rest`, `water`, `palette`, `habit`, `milestone` and declared HTML files. Omitted tools are excluded from [optional fills](TOOLKIT.md). Keep an annual counterpart and at least one useful action. Keep targets needed by the selected interaction.
- `positions` sets preferred top-left points for the same side tools. The host clamps to a safe rail, avoids protected areas and may reduce or omit optional cards. A manual pin takes priority over a suggestion. The clock never moves sideways. If the middle is blocked the renderer tries a compact centered mark, then reports a conflict and leaves the original visible.

Save your complete replacement spec to `layout.json`. Run `fd layout layout.json`, then `fd layout` after the next active tick. Check that `revision` matches the request, `state=applied`, `overlapCount=0`, `issues=[]`, `fullScreenDesktopLayer=false`, `wallpaperPassThrough=true` and `wallpaperBelowIcons=true`. Inspect the actual `panels`, `native`, `other` and `reserved`. `fd layout undo` swaps the previous accepted layout back. `fd layout reset` returns to the profile's original layout. These commands cannot move, delete or click a system widget. They take effect only on the target desktop outside a style preview.

Typical issues are `center-occupied`, `bottom-occupied`, `finder-position-conflict`, `annual-needs-room`, `linked-card-needs-room`, `geometry-unavailable`, `overlap` and `invalid-request`. Fix your own layout, verify the measured screen and recheck. If another desktop host occupies both sides and the center, report what could fit. Never stop that host, delete a widget or report a full desktop without evidence.

![Rendered example with two reserved areas, a centered clock and a row of Finder folders](blend.jpg)

The numbered areas above are **synthetic placeholders**. No user screenshot is bundled. Real-machine evidence and limits are in [Testing](TESTING.md).
