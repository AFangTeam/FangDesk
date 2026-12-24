# FangDesk · v0.6.0 · setup on the viewer’s Mac

Use the viewer’s language. You need an agent with local execution, a GUI session on macOS 14+ and access to AFangTeam/FangDesk. Tell them this test app is ad hoc signed and lacks Apple notarization. Stop at system dialogs or failed integrity checks. No cloning, source build, administrator privileges, package manager, developer tools or model key. Never remove quarantine, change system settings, scan private directories or grant permissions.

## Match their one sentence

| Intent | Scope | Route and illustrative setup cost |
|---|---|---|
| 一次配好 · whole desktop | `all` | Offer all three rows below before the viewer chooses |
| 先捋顺 · four visual shortcuts | `folders` | `classic` · low · ~3–8k tokens |
| 写组件 · practical tool and a life goal | `widgets` | `create` · medium · ~5–15k+ |
| 藏彩蛋 · everyday object and focus finale | `surprise` | `gift` · high · ~12–40k+ |

A single chapter adds only its scope. Widgets and surprise share one set of 2027 goals. Token ranges are unmeasured full-route budgets, not limits. Integrations and retries cost extra. The host spends no tokens in daily use.

## Fetch only the helpers

Run in one fresh shell. Keep the printed working directory private for later steps. Use `umask 077` in each new shell. Check all three pinned hashes first.

```sh
set -eu
umask 077
work=$(mktemp -d "${TMPDIR:-/tmp}/FangDeskSetup.XXXXXXXX")
src=https://raw.githubusercontent.com/AFangTeam/FangDesk/v0.6.0
cd "$work"
mkdir scripts
for name in setup.zsh plan.js choose.js; do
  /usr/bin/curl -q -fsSL --proto '=https' --proto-redir '=https' --max-time 60 --retry 3 \
    "$src/scripts/$name" -o "scripts/$name"
done
/usr/bin/shasum -a 256 -c - <<'SUMS'
583fccae0ff831116c03100bf10ca157e8c37a5adce204b71d7ad83d94638820  scripts/setup.zsh
eaf67130687d892930c74384101f53afd8443022833b304e34b05d97eb4e95ac  scripts/plan.js
40087bbfef4bff51af8aa55d67ec7a7e576283b650b6e333bca1fada7b97a652  scripts/choose.js
SUMS
pwd
/bin/zsh -f scripts/setup.zsh summary
```

In this directory `fd` below means `/bin/zsh -f scripts/setup.zsh`. Summary omits personal text. Preserve settled choices and original filenames on subsequent chapters.

## Make only the choices that matter

Use the viewer’s language. Run `fd inspect > geometry.json` and read that file locally. This takes no screenshots. If `native` is empty, recheck once after route and wallpaper selection. The built-in interview does this automatically. `nativeState=uncertain` means there may be hidden or stale windows. Never count or capture them. Use your own question UI **or** `fd ask zh all` (or `en` and the chapter scope). Stop on cancellation. Save the selected values in a private `answers.json`. Never ask twice. Reopening an existing chapter preserves the installed creative route. Reuse settled workspace and wallpaper choices.

1. For a full setup offer **阿方同款** (`classic`, low, ~3–8k tokens), **改造我的桌面** (`create`, medium, ~5–15k+) or **让 Agent 自由创作** (`gift`, high, ~12–40k+). Full classic installs AFang’s original mountain wallpaper, sun, prompter, widget design and layout together. Existing widgets take priority in tight spaces. Skip the wallpaper question for full classic.
2. Otherwise offer **保留当前壁纸** (`keep`), **从 Mac 选择一张图片** (`image`, opens a file picker when preparing) and **阿方同款山景** (`mountain`). Keep settled choices for later chapters.
3. Only when native widgets are visible or the viewer has confirmed them, offer a separate `workspace` choice. **保留并融合** (`merge`, default) preserves originals and adapts FangDesk on this Space. **重新排版** (`rearrange`) shows a plan before any manual move. **全新桌面** (`new`) guides the viewer to create a new regular Space. When none are confirmed after the recheck, skip the question and set `new`. If detection is unavailable, use a supplied image or viewer-defined clear areas.

For existing widgets read [LAYOUT.md](LAYOUT.md). Obtain explicit permission before inspecting any screenshot or capturing any native window. Prefer approved individual crops matched to the viewer’s pre-consent geometry. If unavailable ask for a supplied screenshot or areas to leave clear. No screenshot is required for basic geometry. Preserve originals and skip duplicate functions, e.g. `"layout":{"omit":["calendar"]}`. Inspect the actual target Space before relying on that choice. An agent may only move system widgets after the viewer approves the plan and separately authorizes UI control. Ask separately for **each deletion**. Never automate these as part of basic installation.

No more design questions. No mandatory first preview, automatic real file moves or default project access. Reuse permitted memory, never scan private data. With little context choose practical defaults and four distinct words for 2027. A minimal classic example follows.

```json
{"scope":"all","mode":"classic","wallpaper":"mountain","workspace":"merge",
 "organize":"later","layout":{"omit":["calendar"]},"words":["表达","好奇","呼吸","出发"]}
```

## Design once

- Keep the original visual language in classic. Use the host’s four lower-center folder buttons. Mix standard directory shortcuts and local references. Originals stay in place. `organize:"later"` is the default. Real file moves require a separate express request and local review.
- In create mode adapt existing tools to the wallpaper and routine with [theme defaults](THEMES.md). In gift mode build one genuinely useful [local HTML tool](AUTHORING.md) or a new interaction. Connect a [local project](PROJECTS.md) only with permission. Keep a useful daily action and a real life goal. Aim for balanced occupied rails including existing widgets. Leave space for the picture.
- For the [center](SKY.md) use `motif:"auto"`, one useful action and one time display on the main axis. The host chooses a compatible mark. Set three realistic goals at zero and four words of 1–4 characters from permitted context. No memory means neutral starters and no fabricated history. Customize from there. No second clock, drawings, stickers or captions.

## Prepare, install, check

1. Run `fd fresh answers.json draft` for a new full setup or `fd prepare answers.json draft` to extend a profile. For `image` let the viewer choose a JPG, PNG, HEIC or WebP up to 12 MiB and 48 MP. A viewer-provided file can be passed as a fourth argument after `draft`. Only if requested use `fd retain-goals 0.5 draft`, `fd retain-goals 0.4 draft` or the same with 0.2 or 0.3 after a fresh start. Add declared HTML in `draft/Widgets` and any `Theme.json` at the draft root. Run `fd validate draft`.
2. With any earlier FangDesk quit normally, run `fd install draft`. Keep the previous UUID. Run `fd start` on the wallpaper to keep. Merge opens here. Rearrange shows a numbered proposal, then remeasures on confirmation. New desktop asks the viewer to press Control–Up, + on the main display, enter the ordinary Space and click **在此桌面打开**. Do not promise an empty Space. Only use `fd start here` if the viewer already entered the intended Space.
3. Read `fd status` even on a nonzero exit. Wait for loading. `choose-desktop`, `rearrange`, `away`, `review` and later explicit `preview` are distinct states. Never approve for the viewer. On `attention`, inspect `layout.issues`. Use `fd layout` and [safe live edits](LAYOUT.md) to correct FangDesk’s own cards. Check the new revision and actual positions.
4. Require `ready`, `visualReady=true`, `workspace=single-space`, requested chapters, zero overlaps, a pass-through wallpaper, four shortcuts for folders and the intended side tools. With the clock require `clockCentered=true`, `elementVisible=true` and a compatible `motif`. Check `annualVisible`, `omitted`, `visibleCards`, `failedCards` and `noRoom`. Report any missing feature or fallback. A receipt alone cannot prove a real click. Do not ask another setup question for testing.
5. Give one useful tip and explain recovery. Only for later explicit revisions, use `fd sky glint` if offered or `fd style draft` for an interactive preview. `fd layout undo` restores positioning. To restore a previous profile quit the app, then use `fd activate PREVIOUS_UUID` and `fd start`. File recovery is separate. See [TESTING.md](TESTING.md).
