# Creating one viewer's desktop

Stay in the private draft. Use `scripts/setup.zsh validate` before installing. The validator checks file shape and limits. Review the code separately. Nothing here grants access to the viewer's files or accounts.

## HTML cards

Write a self-contained UTF-8 fragment for a 344 × 164 point WebKit panel with rounded corners. Use inline CSS, inline JavaScript and optional inline SVG or small data images. The host supplies the doctype, encoding and security policy. Design for a glance, one obvious action and an undo or reset. Prefer system type and readable contrast. Allow for dates, numbers and translations to grow. Avoid hover-only actions, links and keyboard-dependent workflows.

- 1–8 cards in `create`, 0–8 otherwise. Actual capacity depends on the screen. Start with one.
- File names like `Reading.html` must match `[A-Za-z0-9_-]+\.html`. Maximum 512 KiB each. Use real files only.
- Each card has a nonpersistent WebKit data store. Two asynchronous bridge calls provide up to 16 KiB of local JSON per profile and filename. A rename starts a different state. Await writes, handle errors, disable buttons while restoring state and avoid duplicate submissions.
- No remote resources, trackers, external navigation, frames, file controls, widgets that ask for credentials or arbitrary code downloads. The host blocks ordinary network loads and exposes no native command interface. Only install trusted code. Do not describe this as a sandbox for malicious HTML.

```js
const previous = await window.FangDesk.load()     // null on first use
await window.FangDesk.save({ done: true })       // JSON-serializable values only
```

[Reading.html](../Example/Reading.html) demonstrates a seven-day reading habit with local persistence. [Today.html](../Example/Today.html) is a minimal reference. Design a fresh card from the viewer's need. For example, an illustrator who forgets breaks could get a single button that records the last stretch and shows the elapsed time. A stock price ticker needs network access and is outside this host's current capabilities.

Test in FangDesk. Verify the first click, repeat or undo, the result after `reload` and the status receipt. A loaded page can still contain a JavaScript error.

## New Year gifts

Give a memory an object the viewer recognizes. Ask about one concrete moment and the next step it points to. A person who kept postponing a trip might get a folded paper plane. Use their own details with permission. Keep names, sensitive facts and other people's messages out of the gift. It will be visible on their desktop.

Use the new motif as the interactive clock. The regular click starts focus and the small envelope reveals a 12-second transition to 2027. The host supplies the animation, controls, pause, resume and text rehearsal. A custom drawing controls the shape, not the underlying native behavior. No build step is needed.

- Required in `gift` mode: `message` (1–28 characters) and `words` (exactly four short labels of 1–4 characters each). Count Unicode code points conservatively. Use short language-appropriate phrases. Avoid outputting the surprise before the viewer opens it.
- Prefer an original line drawing or a deliberately chosen motif with a short caption. Add colors only when they fit the scene. The viewer can keep their own wallpaper with any motif.
- [A complete paper plane example](../Example/gift.json) shows the format. Invent a different design for a different story. Never substitute the example for personal input.

## Plan reference

A plan is a UTF-8 JSON object up to 64 KiB. Use `version: 1`, one of `classic`, `create` or `gift` for `mode` and one of `mountain` or `keep` for `wallpaper`. Omit unused options. No extra fields, control characters or blank labels.

| Field | Accepted values |
|---|---|
| `motif` | `auto` (default), `sun`, `moon`, `kite`, `lantern`, `constellation`, `drawing` |
| `drawing` | For `drawing` only. 1–16 polylines with 2–60 [x,y] points each. Both coordinates 0–100, origin at top left. Use clean, separated strokes. |
| `caption` | Element name, 1–16 characters |
| `colors` | Two `#RRGGBB` strings |
| `placement` | Preferred [x,y] in normalized primary-screen coordinates from the top left, x 0.33–0.67 and y 0.30–0.48. Leave out for automatic placement and the original ridge alignment. |
| `minutes` | 5, 15, 25, 45, 60 or 90 |
| `goals` | Exactly three objects with a `title` of 1–20 characters, integer `target` between 1 and 99999 and integer `count` from 0 to target. Start personalized goals at zero unless told otherwise. |
| `words`, `message` | See the gift requirements above. |

The active profile holds the saved goals, letter and custom card files in ordinary local storage. The host stores card state and UI preferences in per-profile macOS preferences. Treat all of these as personal data. Do not commit, upload or include them in bug reports.
