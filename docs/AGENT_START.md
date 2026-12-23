# FangDesk setup protocol · v0.2.0

For the viewer's own agent on an interactive Mac. Answer in their language. A chat-only agent without access to that Mac can describe setup but cannot perform it. Read this short file first. Do not clone or scan the Swift sources. Use normal local execution permissions. No sudo, Git, developer tools, package manager or model API key is needed.

## 1 · Ask before installing

Use native multiple-choice prompts, one for each decision. Show all costs **before** selection. If your host has no question tool, use the bilingual macOS dialog below or a numbered conversation. Do not ask twice. Respect cancellation at any point. Never silently choose a route or background.

**What would you like? / 这次想让 Agent 为你做什么？**

| Choice | One-time planning allowance |
|---|---|
| `classic` · 阿方同款 · AFang's original layout and controls | low · ~3–8k tokens |
| `create` · 全新组件 · invent one useful HTML card | medium · ~8–30k+ |
| `gift` · 新年惊喜 · turn a personal detail into an interactive keepsake for 2027 | high · ~12–40k+ |

These are rough examples for a setup conversation, **not measured usage, limits or prices**. Model, context, revisions and troubleshooting can increase the total. The installed app itself uses no model tokens. Stay within any budget the viewer gives. Ask before expanding the scope.

**Keep this wallpaper? / 要保留现在的壁纸吗？**

- `keep` · Keep it. The app looks for a suitable upper-center area locally using a readable primary wallpaper, scene cues, faces, contrast, texture, salient regions and available space. No wallpaper upload. Position is adjustable.
- `mountain` · Show AFang's mountains behind desktop icons until quit. Neither route changes system wallpaper settings.

Mention before installation that this test build is ad hoc signed and unnotarized. The viewer handles macOS prompts. If they decline, stop.

## 2 · Get only the matching files

Check `sw_vers -productVersion` (14 or later) and `uname -m` (arm64 or x86_64). Use the logged-in user's account and a fresh, private working directory. Example in zsh, retaining the absolute paths across tool calls:

```zsh
umask 077
work=$(mktemp -d "${TMPDIR:-/tmp}/FangDeskSetup.XXXXXXXX") || exit 1
src=https://raw.githubusercontent.com/AFangTeam/FangDesk/v0.2.0
mkdir -p "$work/scripts" "$work/draft/Widgets" || exit 1
for name in setup.zsh plan.js choose.js; do
  /usr/bin/curl -q -fsSL --proto '=https' --proto-redir '=https' --max-time 60 \
    "$src/scripts/$name" -o "$work/scripts/$name" || exit 1
done
cd "$work" || exit 1
```

Read the scripts before executing. If a file cannot be verified, stop. Do not pipe remote code into a shell or use another mirror. For the macOS question fallback only, run `/usr/bin/osascript -l JavaScript scripts/choose.js zh` (or `en`). `{"cancelled":true}` means stop. No running app is needed to ask these questions.

## 3 · Write the chosen profile

Write `draft/setup.json` as UTF-8. Always include version 1, the chosen mode and wallpaper. Never print private material into logs. Only prepare the selected route.

- **classic** · Example for a viewer who chose mountains: `{"version":1,"mode":"classic","wallpaper":"mountain"}`. Use `"keep"` for their own wallpaper. Leave `draft/Widgets/` empty. Do not spend tokens on a new design. The goals are editable demo values.
- **create** · Ask what recurring annoyance they want to solve and what should happen in one click. Read [the HTML contract](AUTHORING.md#html-cards), then create an original, reviewed `draft/Widgets/Name.html` and a `"mode":"create"` plan. One card first. No private data integrations, file or web access. If a feature needs unavailable access, explain this and agree on a local alternative first.
- **gift** · Ask for a memory, a small hope for 2027 or a detail the viewer permits you to use. Allow them to nominate already-shared context instead. No browsing their files or history. If needed ask which parts must stay private. Read [the gift contract](AUTHORING.md#new-year-gifts). Create a specific motif, four short words and an original short message in their language. Do not reveal the message in chat, filenames or setup output. Use `"mode":"gift"`. The envelope is part of the app.

For `keep` use `"motif":"auto"` or leave it out for local selection. If making a specific design, ask for a brief description of the scene or use a picture the viewer voluntarily supplies. Adapt the motif, palette and placement. No desktop capture, wallpaper upload or personal-folder scan. The app refines placement even for custom drawings. If the viewer has no preference, leave placement to the app.

## 4 · Validate, install and check

In the working directory, run the following commands **one at a time**. Stop on a failing command. Validation is local. Installation downloads a verified release when needed, creates a new profile and prints the previous ID if present. Save the previous ID for rollback. If it is already running, ask the viewer to quit FangDesk first. Do not terminate unrelated processes or replace an unrecognized installation.

```zsh
/bin/zsh -f scripts/setup.zsh validate "$PWD/draft"
/bin/zsh -f scripts/setup.zsh install "$PWD/draft"
/bin/zsh -f scripts/setup.zsh start
/bin/zsh -f scripts/setup.zsh status
```

- After start, **stop at any macOS security or permission prompt**. Let the viewer decide personally. Never remove quarantine, alter Gatekeeper, re-sign or run the binary directly. [Apple's guidance](https://support.apple.com/en-us/102445) explains the warnings. If the system blocks launch, report “installed, launch pending” and resume only after the viewer has opened the app. Calendar access is optional.
- After launch allow several seconds for WebKit. Retry `status` for up to 20 seconds if loading. Check a fresh live `ready` receipt, matching `mode` and `wallpaper`, `elementVisible=true`, `failedCards=0`, `noRoom=0`, `visibleCards` equal to the intended HTML count, and `mountainLayer` true only for mountains. A receipt confirms loading. Ask the viewer to confirm appearance and one real click before claiming visual acceptance.
- If `analysis=fallback`, disclose that the wallpaper could not be read. Keep it. Ask for a description, offer a custom drawing or manual positioning. If a card does not fit, ask before hiding other cards. The viewer may move built-in widgets and select `重新分析并放置…` from the menu bar. Do not silently change their wallpaper choice.
- For gift, invite them to click the little envelope. For classic, try the 12-second preview in the menu bar. For create, test the action and its persistence. Say which checks actually ran, how to quit, the profile ID, the rollback option and whether usage figures are measured or estimates. Keep the steps short.

The app lives at `~/Applications/FangDesk.app`. Profiles live under `~/Library/Application Support/FangDesk/Profiles/<UUID>/`. The active ID is in `Current` next to `Profiles`. Preferences and HTML state are local to each profile. To restore an earlier profile after quitting use `/bin/zsh -f scripts/setup.zsh activate PREVIOUS-UUID` and start normally. Use `reload` only after reviewing a change to live HTML. No deleting files or sending feedback on the viewer's behalf.
