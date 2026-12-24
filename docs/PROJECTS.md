# A card for an existing local project

Suppose a writer has a draft tracker. A card can show “3 of 8 drafts reviewed” and request one extra completed review. The tracker remains the source of truth. A local adapter is needed for **each** project. FangDesk2027 does not auto-discover or control arbitrary apps.

## Agree on a narrow interface

1. Use a project the viewer has specifically identified. Explain which data will be visible, who can see the desktop, what action might change and where the adapter would be written. Get approval for that scope before inspecting or changing that project. Prefer its existing export or supported API. No scanning home directories, keys, account data, source dumps or clipboard access.
2. Start with a small read-only status view, a time and an offline state. The viewer decides whether one low-risk, reversible, parameterless action is worth adding. Use a specific label. Exclude purchase, deletion, posting, system control and physical actions. A separate program may use model tokens or have other costs. Tell the viewer first.
3. The project writes and consumes JSON using its **own** normal permissions and lifecycle. Never install a daemon or start a hidden service here. If integration is unavailable, show an honest offline state or supply a standalone tool.

## Files and checks

The owner-only location is `~/Library/Application Support/FangDesk/Series7/Ports/<id>/`. Use a unique project id and a fixed action matching `^[a-z][a-z0-9_-]{0,39}$`. No symlinks. Write regular UTF-8 JSON atomically. Each file is limited to 16 KiB. Files are local IPC visible to other processes running as that user. They do not authenticate the sender. Keep sensitive or consequential actions inside the project. Never run strings from an inbox as commands.

The project prepares `state.json`, `Requests/` and `Replies/`. Timestamps are Unix seconds. Expose only the fields designed for the card.

```json
{"version":1,"updated":1800000000,"value":{"title":"Writing","count":3,"goal":8},"actions":["finish-step"],"lastRequest":""}
```

- Start with a card declaration such as `{"file":"Project.html","size":"4x4","project":{"id":"writing-demo"}}`. For writes add `"action":"finish-step","label":"记录完成一轮写作"` inside `project` only after agreement. Use [Project.html](../Example/Project.html) as the view.
- `await FangDesk.project()` gives `status` (`ready`, `offline` or `stale`). State may include `updated`, `value`, `enabled` and `lastRequest`. Over 120 seconds old or over 10 seconds into the future disables actions. Never claim a cached value is current.
- A fresh click in the visible view can call `await FangDesk.request()`. The native dialog shows the project, action and label. The viewer must confirm each time. A scripted click or the sky event alone cannot grant permission. On `queued` the host writes `Requests/<id>.json` with only `version:1`, a fresh UUID `id`, the fixed `action` and `expires` 30 seconds ahead. `declined`, `unavailable` and `pending` are not success.
- A single project consumer validates the action, identifier, version, expiry and exact schema. Apply once, store the identifier with the outcome, refresh state with this `lastRequest` and write `Replies/<id>.json` with `version`, `id`, `action` and boolean `ok`. Make duplicate delivery harmless.
- Poll `await FangDesk.receipt(id)` briefly. Only `confirmed` means a matching acknowledgment **and** refreshed state. Check the returned value against the expected result. For `failed`, `timeout`, `unverified` or a lost response, show the facts and verify in the project. Never retry a write automatically.

## Working demo

[WritingProject.js](../Example/WritingProject.js) is a one-shot example owned by a fictional writing tracker. Run it in a test profile only. It uses the shared `writing-demo` port. Run `/usr/bin/osascript -l JavaScript Example/WritingProject.js prepare` from the project root to publish state. Open the card, confirm a request and within 30 seconds run the same command with `consume` in place of `prepare`. The card checks the updated count. Running `consume` twice leaves the count unchanged on the second pass. For production, implement the matching adapter in the viewer-approved project and verify its actual state. If the viewer no longer wants the connection, remove the capability from the next profile and stop exporting from that project.
