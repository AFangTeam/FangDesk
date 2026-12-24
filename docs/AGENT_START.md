# FangDesk2027 · v0.8.0 · setup on the viewer’s Mac

Use the viewer’s language. You need an agent with local execution, a GUI session on macOS 14+ and access to AFangTeam/FangDesk2027. Tell them this test app is ad hoc signed and lacks Apple notarization. Stop at system dialogs or failed integrity checks. No cloning, source build, administrator privileges, package manager, developer tools or model key. Never remove quarantine, change system settings directly, scan private directories or grant permissions.

The project is **FangDesk2027**. The pinned helpers below download the original v0.8.0 asset `FangDesk-0.8.0-macOS.zip` from the renamed repository. Keep `~/Applications/FangDesk 0.8.app`, `~/Library/Application Support/FangDesk/Series7/` and its recovery journal in place. A repository rename needs no reinstall or migration.

## Match their one sentence

> 用 GitHub 上的 AFangTeam/FangDesk2027，帮我配好阿方同款 Mac 桌面。

This request already selects the complete classic setup. Use `scope:"all"`, `mode:"classic"`, `wallpaper:"mountain"`, `workspace:"merge"` and `organize:"review"`. Skip the style and wallpaper questions. Keep the local file review and macOS permissions under the viewer’s control.

| Intent | Scope | Route and illustrative setup cost |
|---|---|---|
| 一次配好 · whole desktop | `all` | Offer three routes only if the viewer has not chosen one |
| 先捋顺 · 3–5 real Finder folders | `folders` | `classic` · low · ~3–8k tokens |
| 写组件 · practical tool and a life goal | `widgets` | `create` · medium · ~5–15k+ |
| 藏彩蛋 · everyday object and focus finale | `surprise` | `gift` · high · ~12–40k+ |

A single chapter adds only its scope. Widgets and surprise share one set of 2027 goals. Token ranges are unmeasured full-route budgets, not limits. Integrations and retries cost extra. The host spends no tokens in daily use.

## Fetch only the helpers

Run in one fresh shell. Keep the printed working directory private for later steps. Use `umask 077` in each new shell. Check all three pinned hashes first.

```sh
set -eu
umask 077
work=$(mktemp -d "${TMPDIR:-/tmp}/FangDeskSetup.XXXXXXXX")
src=https://raw.githubusercontent.com/AFangTeam/FangDesk2027/5e02730bb179afcf334613a6f144c4336ba8ad96
cd "$work"
mkdir scripts
for name in setup.zsh plan.js choose.js; do
  /usr/bin/curl -q -fsSL --proto '=https' --proto-redir '=https' --max-time 60 --retry 3 \
    "$src/scripts/$name" -o "scripts/$name"
done
/usr/bin/shasum -a 256 -c - <<'SUMS'
8eea4ad86fbdf8b2647dbcb2ea38e578894a9c0037d85d1e2e184493993e9d46  scripts/setup.zsh
b2095a47d442834e6b30035e3e74a4773ab5b4ad3070c536cb4fbdab761e6b8e  scripts/plan.js
4c145519fd9e1bc1870676c9149ddbec9347a24ad234ba221d10a9183917f16d  scripts/choose.js
SUMS
pwd
/bin/zsh -f scripts/setup.zsh summary
```

In this directory `fd` below means `/bin/zsh -f scripts/setup.zsh`. Summary omits personal text. Read `fd catalog` for a compact list of roles, sizes, tools, fill choices, center actions and marks. This command does not look at desktop contents. Preserve settled choices and original filenames on subsequent chapters.

## Make only the choices that matter

Default to `workspace:"merge"` on this regular desktop. Run `fd inspect > geometry.json` locally for visible widget rectangles, without screenshots. For an undecided viewer, use your own question UI **or** capture the output of `fd ask zh all > answers.json` (substitute `en` or one chapter as needed). Stop on cancellation or `cancelled:true`. Never ask twice. Keep earlier answers for later chapters.

1. For a full setup without a chosen route, offer **阿方同款** (`classic`, low, ~3–8k), **改造我的桌面** (`create`, medium, ~5–15k+) and **让 Agent 自由创作** (`gift`, high, ~12–40k+). Full classic applies the original mountain image, sun, prompter and card styling in one pass. Skip the wallpaper question for that option.
2. Otherwise offer **保留当前壁纸** (`keep`), **从 Mac 选择一张图片** (`image`, opens a file picker) and **阿方同款山景** (`mountain`). Reuse a settled answer. Recommend keep for rotating or dynamic wallpapers. No more design questions.

Existing widgets stay put. The app remeasures the target desktop. Where the viewer has already identified a tool, omit the duplicate with `"layout":{"omit":["calendar"]}`, for example. No screenshots by default. Read [LAYOUT.md](LAYOUT.md) for optional authorized crops, explicit reorganization or a new regular Space. Request a new Space only if the viewer asks for one. All Spaces share Desktop files.

Tell the viewer in advance that the app will show real moves and any wallpaper change in one local checklist. The app classifies by local names, types and a limited first-level extension sample in ambiguous directories. Eligible top-level folders and files start checked. Moving changes paths, may sync via iCloud and may break project references. They can uncheck items, exclude folders and possible assets, adjust a destination or cancel. Desktop pictures are off by default. In that same review the viewer can request a preview of up to five pictures from checked files and the first level of checked folders. They select individual photos and confirm once. Never open the preview or pick pictures for them. Never confirm on their behalf. Do not list filenames or use shell commands to move files yourself. Desktop access and Finder automation prompts belong to the viewer. A minimal classic answer follows.

```json
{"scope":"all","mode":"classic","wallpaper":"mountain","workspace":"merge",
 "organize":"review","categoryNames":{"images":"街拍底片","projects":"在做的项目","documents":"文稿与参考"},
 "words":["表达","好奇","呼吸","出发"]}
```

## Design once

- For `all` and `folders` use `organize:"review"`. Aim for **only 3–5 real directories**, centered toward the bottom. Use this person’s words. Leave out `folders` for the host to choose the count and merge related types locally. Supply `categoryNames` for likely roles based on permitted context. If a workflow is already clear, give [3–5 explicit categories](TOOLKIT.md) instead, with matching groups, keywords or extensions. No `shortcut`. Existing recovery records keep their physical categories until restored.
- For `widgets` or `all`, choose the most useful `tools` first. `fill` is a ranked optional list for free space. Include `photo` in either list to try the viewer’s own work. Omit duplicates via `layout.omit`. Never put example photos in the installed profile. The host skips empty albums. Use `fill:[]` if the viewer wants open space. [Tools and examples](TOOLKIT.md)
- In create mode adapt existing tools to the wallpaper and routine with [theme defaults](THEMES.md). In gift mode build one genuinely useful [local HTML tool](AUTHORING.md) or a new interaction. Connect a [local project](PROJECTS.md) only with permission. Keep a useful daily action and a real life goal. Aim for balanced occupied rails including existing widgets. Leave space for the picture.
- For the [center](SKY.md) use `motif:"auto"`, one useful action and one time display on the main axis. The host chooses a compatible mark. Set three realistic goals at zero and four words of 1–4 characters from permitted context. No memory means neutral starters and no fabricated history. Customize from there. No second clock, drawings, stickers or captions.

## Prepare, install, check

1. Use `fd fresh answers.json draft` for a new full design or `fd prepare answers.json draft` for a new chapter. For `image` let the viewer pick a JPG, PNG, HEIC or WebP (≤12 MiB, ≤48 MP) or pass their chosen file after `draft`. Add declared HTML under `draft/Widgets` or a `Theme.json` at the draft root. Only on request, import goals from a previous series after a fresh start with `fd retain-goals 0.6 draft`, `fd retain-goals 0.4 draft` or the same for 0.2, 0.3 or 0.5. Run `fd validate draft`.
2. Quit earlier FangDesk instances normally. Version 0.8 shares the local journal and profiles with 0.7. Use 0.8 for recovery after upgrading. To collect folders missed on 0.7 without losing a personalized setup, prepare a `folders` chapter with the prior wallpaper. For a full redesign use `fresh`. Then run `fd install draft`. Keep the previous UUID. Run `fd start` on the intended desktop. Stay there for the review. On macOS prompts let the viewer decide. Never bypass quarantine, change Finder settings, enable UI automation or grant permissions.
3. Read `fd status` even on a nonzero exit. `loading` and `applying` are temporary. `review` awaits the local viewer. `away` means return to this Space. Optional `choose-desktop`, `rearrange` and `preview` have their own controls. If `attention`, check `layout.issues` and `nativeDesktop`. Use `fd layout` to fix only FangDesk’s cards. If `folderDetail=finder-access-or-positions`, no new moves or picture write began. Tell the viewer to check Finder permission or icon visibility, then retry from the menu. Report when sorting, permission or a crowded desktop prevented placement. A partial file move must not be repeated without another local review.
4. Require `status=ready`, `desktopReady=true`, `visualReady=true`, `workspace=single-space`, `layout.overlapCount=0`, `layout.fullScreenDesktopLayer=false` and the requested chapters. For folders require `folderState=positioned`, `folderShortcuts=0`, `nativeDesktop.onlyCategories=true`, `folderCount=targetFolders` within 3–5, `remaining=0`, `remainingFolders=0`, `otherIcons=0`, `iconsApplied=true`, `positionsVerified=true` and `moved=selected`. Report `moved` for this batch separately from cumulative `recorded` and `groupedFolders`. For leftover items, refer to the private local list and report counts only. A negative count means unknown. If zero were selected, say no files moved. Confirm `nativeDesktop.wallpaper` is `applied` for an actual change or `kept` for requested keep. With the clock require `clockCentered=true`, `elementVisible=true` and the chosen action. Inspect `annualVisible`, `omitted`, `visibleCards`, `failedCards` and `noRoom`. Check `supplements`, `albumVisible`, `albumCount`, `albumUnavailable` and `albumSource` (`desktop`, `manual`, `theme`, `none`). Mention omissions and fallbacks. Receipts cannot prove a real click.
5. Report the counts, one useful interaction and recovery. **Quit retains files and wallpaper**. From the original desktop the viewer can select **还原原桌面并退出…**. On an explicit undo request, `fd restore` opens the local confirmation even after quitting. Unchanged loose files and original folders return only when names are free. New contents inside an old folder travel with it. New files directly in a category stay there. Keep local recovery records. `fd layout undo` only undoes positioning. For later design changes use `fd sky glint` when available or `fd style draft` for a preview. To switch profiles quit, run `fd activate PREVIOUS_UUID` and `fd start`. See [TESTING.md](TESTING.md).
