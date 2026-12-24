# FangDesk · v0.7.0 · setup on the viewer’s Mac

Use the viewer’s language. You need an agent with local execution, a GUI session on macOS 14+ and access to AFangTeam/FangDesk. Tell them this test app is ad hoc signed and lacks Apple notarization. Stop at system dialogs or failed integrity checks. No cloning, source build, administrator privileges, package manager, developer tools or model key. Never remove quarantine, change system settings directly, scan private directories or grant permissions.

## Match their one sentence

| Intent | Scope | Route and illustrative setup cost |
|---|---|---|
| 一次配好 · whole desktop | `all` | Offer all three rows below before the viewer chooses |
| 先捋顺 · four real Finder folders | `folders` | `classic` · low · ~3–8k tokens |
| 写组件 · practical tool and a life goal | `widgets` | `create` · medium · ~5–15k+ |
| 藏彩蛋 · everyday object and focus finale | `surprise` | `gift` · high · ~12–40k+ |

A single chapter adds only its scope. Widgets and surprise share one set of 2027 goals. Token ranges are unmeasured full-route budgets, not limits. Integrations and retries cost extra. The host spends no tokens in daily use.

## Fetch only the helpers

Run in one fresh shell. Keep the printed working directory private for later steps. Use `umask 077` in each new shell. Check all three pinned hashes first.

```sh
set -eu
umask 077
work=$(mktemp -d "${TMPDIR:-/tmp}/FangDeskSetup.XXXXXXXX")
src=https://raw.githubusercontent.com/AFangTeam/FangDesk/v0.7.0
cd "$work"
mkdir scripts
for name in setup.zsh plan.js choose.js; do
  /usr/bin/curl -q -fsSL --proto '=https' --proto-redir '=https' --max-time 60 --retry 3 \
    "$src/scripts/$name" -o "scripts/$name"
done
/usr/bin/shasum -a 256 -c - <<'SUMS'
681e115d5be84f2c823e0d4979b85d87d21f5cc34a4683c5245e53466bb19d8e  scripts/setup.zsh
051b089a8fd1b603a6702a534c2830e19a8d9e3c5dde0fa472974b2e00ffec8b  scripts/plan.js
86f9804f772f4241b9d9b167ff614af13700ea10aa7b2ca738dbcc73dd890e03  scripts/choose.js
SUMS
pwd
/bin/zsh -f scripts/setup.zsh summary
```

In this directory `fd` below means `/bin/zsh -f scripts/setup.zsh`. Summary omits personal text. Preserve settled choices and original filenames on subsequent chapters.

## Make only the choices that matter

Default to `workspace:"merge"` on this regular desktop. Run `fd inspect > geometry.json` locally for visible widget rectangles, without screenshots. Use your own question UI **or** capture the output of `fd ask zh all > answers.json` (substitute `en` or one chapter as needed). Stop on cancellation or `cancelled:true`. Never ask twice. Keep earlier answers for later chapters.

1. For the full setup offer **阿方同款** (`classic`, low, ~3–8k), **改造我的桌面** (`create`, medium, ~5–15k+) and **让 Agent 自由创作** (`gift`, high, ~12–40k+). Full classic applies the original mountain image, sun, prompter and card styling in one pass. Skip the wallpaper question for that option.
2. Otherwise offer **保留当前壁纸** (`keep`), **从 Mac 选择一张图片** (`image`, opens a file picker) and **阿方同款山景** (`mountain`). Reuse a settled answer. Recommend keep for rotating or dynamic wallpapers. No more design questions.

Existing widgets stay put. The app remeasures the target desktop. Where the viewer has already identified a tool, omit the duplicate with `"layout":{"omit":["calendar"]}`, for example. No screenshots by default. Read [LAYOUT.md](LAYOUT.md) for optional authorized crops, explicit reorganization or a new regular Space. Request a new Space only if the viewer asks for one. All Spaces share Desktop files.

Tell the viewer in advance that the app will show real moves and any wallpaper change in one local checklist. Moving files changes paths, may sync via iCloud and may break project references. They can uncheck files, exclude media, change destinations or cancel. Never confirm on their behalf. Do not list filenames or use shell commands to move files yourself. Desktop access and Finder automation prompts belong to the viewer. A minimal classic answer follows.

```json
{"scope":"all","mode":"classic","wallpaper":"mountain","workspace":"merge",
 "organize":"review","words":["表达","好奇","呼吸","出发"]}
```

## Design once

- For `all` and `folders` keep `organize:"review"`. Use four [categories](AUTHORING.md) in the order media, projects, images and general documents. Personalize names and add explicit rules from permitted context. Automatic defaults work without reading private files. The app creates Finder directories, matches their icons to the wallpaper, records original locations and moves only selected files. Never supply `shortcut`. `later` explicitly defers file work and cannot complete a desktop.
- In create mode adapt existing tools to the wallpaper and routine with [theme defaults](THEMES.md). In gift mode build one genuinely useful [local HTML tool](AUTHORING.md) or a new interaction. Connect a [local project](PROJECTS.md) only with permission. Keep a useful daily action and a real life goal. Aim for balanced occupied rails including existing widgets. Leave space for the picture.
- For the [center](SKY.md) use `motif:"auto"`, one useful action and one time display on the main axis. The host chooses a compatible mark. Set three realistic goals at zero and four words of 1–4 characters from permitted context. No memory means neutral starters and no fabricated history. Customize from there. No second clock, drawings, stickers or captions.

## Prepare, install, check

1. Use `fd fresh answers.json draft` for a new full design or `fd prepare answers.json draft` for a new chapter. For `image` let the viewer pick a JPG, PNG, HEIC or WebP (≤12 MiB, ≤48 MP) or pass their chosen file after `draft`. Add declared HTML under `draft/Widgets` or a `Theme.json` at the draft root. Only on request, import goals from a previous series after a fresh start with `fd retain-goals 0.6 draft`, `fd retain-goals 0.4 draft` or the same for 0.2, 0.3 or 0.5. Run `fd validate draft`.
2. With earlier FangDesk instances quit normally, run `fd install draft`. Keep the previous UUID. Run `fd start` on the intended desktop. Stay there for the review. On macOS prompts let the viewer decide. Never bypass quarantine, change Finder settings, enable UI automation or grant permissions.
3. Read `fd status` even on a nonzero exit. `loading` and `applying` are temporary. `review` awaits the local viewer. `away` means return to this Space. Optional `choose-desktop`, `rearrange` and `preview` have their own controls. If `attention`, check `layout.issues` and `nativeDesktop`. Use `fd layout` to fix only FangDesk’s cards. If `folderDetail=finder-access-or-positions`, no new moves or picture write began. Tell the viewer to check Finder permission or icon visibility, then retry from the menu. Report when sorting, permission or a crowded desktop prevented placement. A partial file move must not be repeated without another local review.
4. Require `status=ready`, `desktopReady=true`, `visualReady=true`, `workspace=single-space`, `layout.overlapCount=0`, `layout.fullScreenDesktopLayer=false` and the requested chapters. For folders require `folderState=positioned`, `folderShortcuts=0`, `nativeDesktop.folderCount=4`, `iconsApplied=true`, `positionsVerified=true` and `moved=selected`. Distinguish the current batch from cumulative `recorded`. If zero were selected, say no files moved. Confirm `nativeDesktop.wallpaper` is `applied` for an actual change or `kept` for requested keep. With the clock require `clockCentered=true`, `elementVisible=true` and the chosen action. Inspect `annualVisible`, `omitted`, `visibleCards`, `failedCards` and `noRoom`. Mention omissions and fallbacks. Receipts cannot prove a real click.
5. Report the counts, one useful interaction and recovery. **Quit retains files and wallpaper**. From the original desktop the viewer can select **还原原桌面并退出…**. On an explicit undo request, `fd restore` opens the local confirmation even after quitting. Unchanged files return only when names are free. New content and conflicts stay safe. Keep local recovery records. `fd layout undo` only undoes positioning. For later design changes use `fd sky glint` when available or `fd style draft` for a preview. To switch profiles quit, run `fd activate PREVIOUS_UUID` and `fd start`. See [TESTING.md](TESTING.md).
