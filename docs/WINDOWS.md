# FangDesk2027 for Windows · agent setup

[中文说明](../Windows/README.zh-CN.md) · [Windows user guide](../Windows/README.md) · [macOS agent guide](AGENT_START.md)

Use a regular Windows session with access to this PC. Leave the Mac app, scripts and GitHub's default Mac release alone. A Windows **preview** is available at [windows-v0.1.0](https://github.com/AFangTeam/FangDesk2027/releases/tag/windows-v0.1.0). Prefer Windows 11 x64. The app targets .NET Framework 4.8 on Windows. The developer SDK, Git, Node, Python, an administrator session and Computer Use are unnecessary. HTML cards need the [Microsoft Edge WebView2 Runtime](https://learn.microsoft.com/en-us/microsoft-edge/webview2/concepts/distribution). Built-in cards and the wallpaper use WPF.

> 用 GitHub 上的 AFangTeam/FangDesk2027，帮我配一套适合我的 Windows 桌面。

> 用 GitHub 上的 AFangTeam/FangDesk2027，帮我配好阿方同款 Windows 桌面。

1. Keep the viewer's previous choices. Otherwise ask **once** in their language. Offer **阿方同款** (`classic`, about 3–8k tokens), **改造我的桌面** (`create`, about 5–15k+) or **让 Agent 自由创作，给我惊喜** (`gift`, about 12–40k+). These estimates vary with context and model. Daily use of the supplied host is local.
2. A request for AFang's exact setup means full `classic` and `mountain`. Skip both questions. For the other two, ask only for the wallpaper if unknown. Offer current (`keep`), local file picker (`pick`) or original mountains (`mountain`). The viewer chooses a file locally. Never ask them to open a terminal, design the layout or choose colors.
3. Use the local recipe below for one review, even for the classic route. Do not ask the same questions in the app. If the request is a surprise, use consented context to deliver one specific interaction that matters. Templates are starting points. Invent your own or build independently. Keep sensitive details out of visible text, logs, downloads and source control. Never guess relationships, addresses, schedules or private goals.

## Get the Windows release

The tag `windows-v0.1.0` and the asset `FangDesk2027-Windows-0.1.0.zip` are specific to Windows. Prefer a matching, verified copy outside the desktop if one already exists. Inspect the download and commands. The preview has no Authenticode signature. Preserve download markings and Windows security choices. Stop for a block, cancellation, unexpected shell dialog or failed verification. No execution-policy changes, elevated session, unblock commands or click automation.

```powershell
$ErrorActionPreference = 'Stop'
$repo = 'AFangTeam/FangDesk2027'
$tag = 'windows-v0.1.0'
$label = 'FangDesk2027-Windows-0.1.0'
$info = Invoke-RestMethod -UseBasicParsing -Uri "https://api.github.com/repos/$repo/releases/tags/$tag"
if ($info.draft -or $info.tag_name -ne $tag -or !$info.prerelease) { throw 'Unexpected tag' }
$assets = @($info.assets | Where-Object { $_.name -eq "$label.zip" -and $_.state -eq 'uploaded' })
if ($assets.Count -ne 1 -or $assets[0].digest -notmatch '^sha256:[a-f0-9]{64}$') { throw 'Missing archive digest' }
$base = "https://github.com/$repo/releases/download/$tag"
$temp = Join-Path $env:TEMP ('FangDesk-' + [guid]::NewGuid().ToString('N'))
$dest = Join-Path $env:LOCALAPPDATA ('Programs\FangDesk2027\' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temp,$dest | Out-Null
$zip = Join-Path $temp "$label.zip"
Invoke-WebRequest -UseBasicParsing -Uri "$base/$label.zip" -OutFile $zip
Invoke-WebRequest -UseBasicParsing -Uri "$base/$label.zip.sha256" -OutFile "$zip.sha256"
$hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
if ("sha256:$hash" -ne $assets[0].digest -or (Get-Content -Raw -LiteralPath "$zip.sha256").Trim() -ne "$hash  $label.zip") { throw 'Checksum mismatch' }
Expand-Archive -LiteralPath $zip -DestinationPath $dest
$folder = Join-Path $dest $label
$exe = Join-Path $folder 'FangDesk.exe'
if (!(Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Incomplete download' }
if (!(Get-Item -LiteralPath $exe -Stream Zone.Identifier -ErrorAction SilentlyContinue)) {
    Set-Content -LiteralPath $exe -Stream Zone.Identifier -Value "[ZoneTransfer]`r`nZoneId=3" -Encoding ASCII
}
```

For an existing trusted copy, reuse its complete extracted folder. If another copy is active, use its tray command **Load agent plan…** with the viewer or ask them to quit normally before a new command-line review. Never terminate the process. Keep user state and the previous version in place. Keep the local package intact. Confirm a successful launch before reporting installation.

## Create one local plan

Put a UTF-8 `plan.json` in a **private new directory outside the desktop and repository**. Use the fields that help this person. Here is a minimal full classic plan.

```json
{"mode":"classic","scope":"all","wallpaper":"mountain","organize":"review"}
```

For any mode, the host can infer 3–5 categories from types and a shallow extension sample of existing folders. If available, use non-sensitive context to set labels, goals and four short words. Avoid dumping filenames into chat. Examples are packaged in `Examples`. [Writer](../Example/Writer.json) shows custom labels and file rules. [Daily](../Windows/Examples/Daily.json) uses a packing list. [Paper plane](../Example/PaperPlane.json) and [Postcard](../Windows/Examples/Postcard.json) link original artwork and an illustrated letter. Their stories are fictional.

- `scope` is `all`, `folders`, `widgets` or `surprise`. These last three are standalone profiles. Use `keep` for the first two standalone scopes. For a full desktop prefer one complete plan. To add one tool to an existing design, merge it into a **copy** of the current local plan and copy over the needed local cards, then review the new profile. Never edit active files or recovery records.
- `organize:"review"` is the default for full desktops. Use `later` if the viewer wants no file moves. You may supply 3–5 `folders` with unique short Windows names and optional `keywords`, `extensions` without a dot, or `groups`. Group names are `images media audio projects captures documents admin archives other`. Matching uses that rule priority. A previous set is reused until restored. Public items and protected files stay. Only the viewer may opt in to moving individual personal shortcuts or select them together in the review. The program they point to stays in place. Unchecked items mean the desktop can have more icons.
- `tools` can list `calendar hour year wishes resume water habit rest milestone palette photo`. Put high priorities first. `fill` supplies extra tools. `photo` is optional and off until the viewer selects specific images from the local review. `milestone` takes `{"title":"Trail day","date":"2027-05-14"}`. Set `habit` to a short string. Three `goals` have a short `title`, a positive integer `target` and an optional `count`. The four `words` appear after focus.
- Choose `tone` from `auto sunrise coast night`. For per-card styles put the contents of [Theme.json](../Example/Theme.json) inside `theme`. Windows supports `paper`, `ink`, `accent`, `side`, `crop` for photos and `size` at `1x1`, `2x1` or `4x4`. Text-heavy tiles use at least 2×1. Landscape decorations support `ridges waves orbit dots plain`. Mac SF Symbol names are ignored. Reserve room for a third-party panel with `"layout":{"basis":[1920,1080],"reserved":[[0,0,340,430]]}` in primary-screen units. `omit` can hide a named card. Never assume the tool can identify third-party widgets or inspect a screenshot without permission.
- A wallpaper action may be `focus` (`minutes` from 1–180), `progress`, `plan`, `water`, `habit`, `rest`, `reflection` with `message`, `unfold` or `card` with a matching HTML `target`. Use `motif:"auto"`, a [named shape](SKY.md) or bounded numeric `skyLines` with `ink` or `trace`. Windows uses its own color, texture and layout analysis. It does not run Apple Vision. Keep the time centered, the click target near the center of your drawing and leave room for desktop icons. Busy scenes can get a glint or no accent.
- Use the four [card recipes](CARDS.md) inside `cards` with their existing local fields. Templates ship in the package. Never substitute an invented schedule. For a custom `{"file":"Sketch.html","side":"right","size":"2x1"}`, place that self-contained UTF-8 file beside the plan. Use a simple English file name, ≤384 KiB, inline code and no external assets. A card can call `await window.FangDesk.load()` and `await window.FangDesk.save(value)` for a small JSON value under 8 KiB. Listen for `fangdeskactivate` and call `event.preventDefault()` to acknowledge a linked tap. No system command, calendar, project port, credential or arbitrary file bridge is exposed. Only install trusted HTML. The local files are readable to the current user.

## Validate, review, read back

Write the plan with a proper JSON serializer. Preserve number and array types. Use the current Windows language by default or set `language` to `zh` or `en`. If using Windows PowerShell 5.1 do not silently reduce JSON serialization depth.

```powershell
# Set $plan to the absolute path of your saved local JSON file.
$plan = (Resolve-Path -LiteralPath $plan -ErrorAction Stop).Path
$quoted = '"' + $plan + '"'
$check = Start-Process -FilePath $exe -ArgumentList @('--validate',$quoted) -Wait -PassThru
if ($check.ExitCode -ne 0) { throw 'Check the plan, templates and local files' }
$session = Start-Process -FilePath $exe -ArgumentList @('--review',$quoted) -PassThru
$status = Join-Path $env:LOCALAPPDATA 'FangDesk2027\Windows\status.json'
```

Explain that real paths change, OneDrive can sync moves and project links may break. Let the viewer confirm or cancel the single review and handle all Windows prompts. Never confirm on their behalf. Do not bypass the review with shell moves. No screenshot is necessary.

Never dismiss a Windows security dialog. If WebView2 is unavailable, preserve the plan, explain the optional runtime and offer a WPF version of the same useful action.

After confirmation, wait for a fresh receipt. Read it only if `pid` matches the running instance. Handle `cancelled`, `interrupted` and `partial-restore` as incomplete. Never retry moves without another local review. Require `operation:"active"`, `desktopVisible:true` for visible components, `clockCentered:true` for clock plans, the expected `sideWidgets` and `htmlReady == htmlExpected`. A linked card needs `boundCardReady:true`. Check actual `motif` and `artwork`. `artClickThrough` describes the decorative layer only. A separate small region handles clicks. `focusActive` and `focusPaused` follow a focus tap. If you requested replacement check `wallpaper:"verified"`. For sorting check `organizerComplete`, `folderCount`, `moved`, `skipped`, `onlyCategories` and `placement`. Only `verified` means the lower row was measured. Auto-arranged, hidden or unavailable icons must be reported honestly. Check `selectedPhotos` and `photoShown` if the viewer opted into a gallery. `wallpaperReadable` indicates whether the host could sample the picture. A status receipt cannot prove a physical click or subjective satisfaction. Test the intended interaction where authorized. Diagnose issues from counts, without sending personal data.

Right-click the notification-area icon for refresh, hide, previous widgets, restore or quit. **Review new files…** reuses the last verified categories without changing the profile, wallpaper or positions. It keeps the current album out of sorting. No background watcher moves later files. Quit keeps wallpaper and file changes. A profile switch changes widgets only. To undo the actual moves, choose **Restore desktop and quit** or after quitting run `FangDesk.exe --restore`. Only the viewer confirms. Preserve the recovery record and any conflicts.
