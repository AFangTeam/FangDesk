# FangDesk · v0.5.0 · setup on the viewer’s Mac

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

Run in one fresh shell. Keep the printed working directory for later steps. Check all three pinned hashes first.

```sh
set -eu
umask 077
work=$(mktemp -d "${TMPDIR:-/tmp}/FangDeskSetup.XXXXXXXX")
src=https://raw.githubusercontent.com/AFangTeam/FangDesk/v0.5.0
cd "$work"
mkdir scripts
for name in setup.zsh plan.js choose.js; do
  /usr/bin/curl -q -fsSL --proto '=https' --proto-redir '=https' --max-time 60 --retry 3 \
    "$src/scripts/$name" -o "scripts/$name"
done
/usr/bin/shasum -a 256 -c - <<'SUMS'
fbea1e016d16094d8a561de541a189e510308d317abd0619c23fe369a0fb259f  scripts/setup.zsh
b72cd8c0832d528d2aea4f1e7d2282afb399a6cef5b37eee03dd08706a4b57a3  scripts/plan.js
5046c0b8dff2d9ce7b0ce54c84e57141a690a400e66159873adfee1f9b0c6002  scripts/choose.js
SUMS
pwd
/bin/zsh -f scripts/setup.zsh summary
```

In this directory `fd` below means `/bin/zsh -f scripts/setup.zsh`. Summary omits personal text. Preserve settled choices and original filenames on subsequent chapters.

## One interview, one design

Use your question UI **or** run `fd ask zh all` once (substitute `en` or the requested scope). Stop on `cancelled`. Save the returned base JSON as `answers.json`, then add the personal fields below. Never decide consent for the viewer.

1. For `all` show all costs. **阿方同款** `classic` goes straight to mountains with the built-in layout, sun and prompter. Skip the wallpaper and tone questions. **按我的桌面改造** `create` preserves native features. **自由创作** `gift` lets you invent a useful interaction. For the last two or a standalone chapter ask `keep` or `mountain` once. Preserve the established wallpaper on chapter additions. For `create` offer `tone` of `auto`, `coast`, `sunrise` or `night`. A readable wallpaper becomes a local still. With permission only, `fd scene --landscape-only` shares up to four landscape hints. Never send screenshots or images out.
2. For folders offer `organize:"later"` first. It shows four searchable local categories, with consent on first browse. `"review"` allows a type count via `fd survey --counts-only` and a local checklist. Warn that real moves change paths across Spaces and may sync to iCloud. Only the viewer selects and confirms. Never enumerate names yourself.
3. Use relevant context they permitted. If needed ask one short question covering a recurring task and a 2027 wish. Choose **four distinct words** yourself from this context, 1–4 characters each. Do not recycle the example, ask them to write the words or invent memories. Include three achievable goals, at least one outside work. Preserve real counts. Keep the reveal private.

A full example with fictional details follows. Omit unrelated fields for a chapter. Every setup with `surprise` requires `words`. Folders alone need neither words nor goals.

```json
{"scope":"all","mode":"classic","wallpaper":"mountain","organize":"later",
 "folders":[{"name":"录音"},{"name":"设计稿"},{"name":"参考图"},{"name":"读书笔记"}],
 "goals":[{"title":"录一期节目","target":12,"count":0},{"title":"读一本书","target":6,"count":0},{"title":"周末徒步","target":24,"count":0}],
 "words":["表达","好奇","呼吸","出发"]}
```

- Keep four unique short labels. The defaults cover media, projects/archives, pictures/references and documents/other. Add `keywords` or `extensions` for exceptions. Keep the original illustrations on the mountains. Never rename previously confirmed physical folders.
- **Classic** needs no more files. **Create** starts from [Tailored.json](../Example/Tailored.json). Choose useful `tools`, e.g. `["hour","calendar","photo"]`. Preserve built-in behaviors. Prefer automatic colors or [one small theme](THEMES.md). Avoid rewriting working controls in HTML.
- **Gift** uses [AUTHORING.md](AUTHORING.md). Build one genuinely useful control or object from their habits. Connect a [specific local project](PROJECTS.md) only with explicit scope and permission. Use offline tools otherwise. Keep the center clear, sides balanced and sparse. Choose one `action` such as `"focus"`. A normal timer ends with 2027 and four words. No message needed.
- **Every clock** follows [the visual rules](SKY.md). Use `"motif":"auto"`. One centered time, one matching mark, one useful click. No decorative objects, manual positions, custom clock colors, freehand drawings or second clock in HTML. Personalize the action, side cards and words.

## Prepare, show and verify

1. `fd prepare answers.json draft` extends the selected profile. Use `fd fresh answers.json draft` for an agreed independent start, including a clean classic after customization. Only if requested, after `fresh` use `fd retain-goals 0.4 draft` (also `0.2` or `0.3`) to carry prior wishes and counts with new words. Add declared HTML files in `draft/Widgets/` and any theme at the draft root. Run `fd validate draft`. Summarize actions without spoiling the reveal.
2. Have the viewer quit any existing FangDesk normally. `fd install draft` checks the versioned ZIP, checksum, signature integrity and app identity or reuses the verified app. Keep the previous UUID. Run `fd start` from the wallpaper to keep. Ask the viewer to use Control–Up, + on the main display, enter that regular Space and click **在此桌面打开**. Prefer no widgets. Only use `fd start here` when they have already selected and confirmed that Space.
3. `fd status` prints a private-text-free receipt and exits nonzero until ready. Wait briefly for `loading`. `choose-desktop`, `away` and `review` need the viewer. `preview` means show **one** live design. For a clock inspect `skyChoices` and `skyRecommendation`. Keep the recommendation unless a listed alternative fits their habits better. For example, use `fd sky glint` once for a quieter look only if offered. Verify `theme` matches the returned ID. For a larger revision merge the mark into `Theme.json` and use `fd style draft`. The viewer clicks **保留这套** or cancels. Never approve on their behalf.
4. Confirm `ready`, `visualReady`, `workspace=single-space`, requested chapters, four `folderShortcuts` when applicable, `annualVisible`, `elementVisible`, card count and `omitted`. With the clock enabled require `clockCentered=true`, `motif` in `skyChoices` and the same action. Check `skyAdjusted`. Report any fallback or missing item. Only `folderState=positioned` verifies a new physical placement. Test one real interaction with the viewer. Verify a project action separately.
5. Give the viewer one daily tip and recovery steps. For a theme, use the menu’s previous appearance. For a profile, quit, run `fd activate PREVIOUS_UUID` then `fd start`. File recovery is separate. See [TESTING.md](TESTING.md).
