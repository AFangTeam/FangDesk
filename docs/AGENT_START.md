# FangDesk · v0.3.0 · viewer setup

Use this guide on the viewer's own Mac, in their language. The viewer needs a local agent, macOS 14+ and a GUI session. Use AFangTeam/FangDesk only. No clone, Swift build, Xcode, admin access or model key. Keep unrelated memory, projects, names and file contents private. The test app is ad hoc signed and unnotarized. Say this before installing. Leave every macOS decision to the viewer.

## Identify the request first

| Intent in the viewer's words | Scope | What changes |
|---|---|---|
| 先捋顺 · sort loose files | `folders` | Four illustrated Finder folders below center, with a private preview |
| 写组件 · design around daily friction and a habit | `widgets` | A useful action, a personal 2027 plan and balanced sides |
| 藏彩蛋 · a small encouragement in the wallpaper | `surprise` | An interactive object, its own everyday function and a personal reveal |
| 一次配好 · set up my desktop | `all` | All three chapters in **one** interview, plan and install |

A chapter works alone. `widgets` and `surprise` each include a 2027 plan, shared when combined. Continue an existing design without repeating settled questions. Do not execute the other chapters just because the reference includes them.

## Get the three small helpers

Run the block in one new shell, with normal user permissions. Keep its printed working directory for subsequent commands. Check the hashes before running the scripts. Do not fetch or execute a moving branch.

```sh
set -eu
umask 077
work=$(mktemp -d "${TMPDIR:-/tmp}/FangDeskSetup.XXXXXXXX")
src=https://raw.githubusercontent.com/AFangTeam/FangDesk/v0.3.0
cd "$work"
mkdir scripts
for name in setup.zsh plan.js choose.js; do
  /usr/bin/curl -q -fsSL --proto '=https' --proto-redir '=https' --max-time 60 \
    "$src/scripts/$name" -o "scripts/$name"
done
/usr/bin/shasum -a 256 -c - <<'SUMS'
56719c822fb7251cb4c92a472b894b3e9012b25dfa649761c2a38681a03f9e3c  scripts/setup.zsh
69e61c2fa5a20971b864c988fcf973422f02146793c6ba9b9b9152c005d427b6  scripts/plan.js
af3c438951ce931f302a72defb863c2ef29d4f4545b0aead4753867e9f4307d4  scripts/choose.js
SUMS
pwd
/bin/zsh -f scripts/setup.zsh summary
```

Below, `fd` means `/bin/zsh -f scripts/setup.zsh` from that directory. An existing profile is summarized without its text. If the viewer requests a separate start, `fresh` keeps the previous profile available. Otherwise use `prepare` and preserve prior work, filenames, confirmed folder names and wallpaper. A new classic setup alongside custom work needs a separate profile.

## Ask once, then design

Use your own choice UI **or** run `fd ask zh all` (English `en`, or replace `all` with the chapter). The latter returns the base JSON. Stop on `cancelled`. Never answer on the viewer's behalf.

1. For `all`, ask how freely to design. Show all choices and approximate setup budgets **before** they choose. `classic` 阿方同款 · low ~3–8k tokens. `create` 一起设计 · medium ~8–30k+. `gift` 交给 Agent 惊喜 · high ~12–40k+. These are planning examples, unmeasured and uncapped. Debugging or new integrations may use more. Daily use of FangDesk costs no model tokens. For a single chapter explain the corresponding tier (in table order) and skip the route picker.
2. For a full setup or first chapter ask `keep` 保留我的壁纸 or `mountain` 阿方山景 until quit. Both preserve the system setting. A readable local image drives color, subject avoidance and placement. If the viewer also agrees to share up to four landscape words with you, `fd scene --landscape-only` helps design for `keep`. Never send their wallpaper, screenshot or file path. No hints? Use `auto` or ask for one visual detail.
3. Only for folders or all, offer `review` or `later`. Review permits top-level type totals via `fd survey --counts-only` and an on-Mac checklist. Only the viewer can confirm real moves. Warn about changed paths, projects and iCloud. Later skips the scan and folder creation. Don't list the desktop yourself.
4. Use one or two relevant details the viewer shared or permitted you to remember. If needed, ask one short question about an everyday nuisance and one thing they want for 2027. Avoid inventing intimate memories. Preserve the surprise. For a known local project, offer one named connection and scope first. Follow [PROJECTS.md](PROJECTS.md) only with agreement. Otherwise choose an offline action.

## Prepare one answer file

Save `answers.json` in the temporary working directory. Start with the answers, add only fields for the requested scope. Example of a full classic profile with deferred sorting, using imaginary details:

```json
{"scope":"all","mode":"classic","wallpaper":"mountain","organize":"later",
 "folders":[{"name":"录音"},{"name":"设计稿"},{"name":"参考图"},{"name":"读书笔记"}],
 "goals":[{"title":"录一期节目","target":12,"count":0},{"title":"读一本书","target":6,"count":0},{"title":"周末徒步","target":24,"count":0}],
 "words":["表达","好奇","呼吸","出发"]}
```

- Folders use four short unique names based on how they retrieve work. In order, the default groups are media, projects and archives, pictures and references, then documents and other files. Each folder may add lowercase `extensions` without dots and `keywords` for other categories. First matching keyword wins, then extension, then defaults. Keep the original four drawings on mountain. Positioning is automatic.
- Keep classic inexpensive. Personalize three goals, four words and folder names as applicable. Leave the original side cards, focus sun and drop-to-rehearse interaction intact. No custom HTML needed.
- For tools, prefer an existing interaction when it fits. For `create` co-design around one actual need. For `gift` invent the tool **and** the surprise. Both full routes require a practical tool, three goals, four words and a personal interaction. Read [AUTHORING.md](AUTHORING.md) only for these or a creative chapter. Chapter defaults are `folders → classic`, `widgets → create`, `surprise → gift`. Drop fields from unrelated chapters.

## Install and check

1. Run `fd prepare answers.json draft`. Use `fd fresh answers.json draft` for an agreed separate profile. Write any declared new HTML directly into `draft/Widgets/`. Run `fd validate draft`. Show the intended change and explain the action. Avoid spoiling the reveal.
2. Ask the viewer to quit an existing FangDesk normally if needed. Run `fd install draft` once. Retain the printed previous UUID for recovery. The first install verifies the versioned release ZIP, checksum, app integrity and bundle identity. A matching app is reused.
3. Run `fd start` via normal Launch Services. Pause at any system prompt. Never bypass protections or approve file moves. Use `fd status` after opening. Retry briefly for `loading`. A `review` needs the viewer. Check live `ready`, expected chapters, annual and object visibility when requested, card count and `omitted`. Only `folderState=positioned` verifies the current placement. Report deferred, partial, previous and fallback separately. A ready app cannot prove a project action. Verify that separately.
4. Show one daily action and how to undo it. Leave local draft and rollback locations with the viewer. After quitting, `fd activate PREVIOUS_UUID` then `fd start` restores that visual profile. Use the menu in the original folder configuration for file recovery. For questions see [TESTING.md](TESTING.md).
