#!/bin/zsh -f
# Viewer installer. No developer tools, administrator privileges or Git required.
emulate -LR zsh
set -eu
setopt pipefail
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
readonly here=${0:A:h}
readonly version=0.9.0
readonly owner=AFangTeam
# The public project name changed. The published app, asset names and recovery paths stay stable.
readonly project=FangDesk2027
readonly repository="https://github.com/$owner/$project"
readonly asset="FangDesk-$version-macOS.zip"
readonly base="$repository/releases/download/v$version"
readonly root="$HOME/Library/Application Support/FangDesk/Series7"
readonly app="$HOME/Applications/FangDesk 0.9.app"
fail(){ print -ru2 -- "$*";exit 1; }
show(){ print -r -- "$*"; }
system_check(){
  (( EUID != 0 )) || fail 'Run as the logged-in viewer, not as root.'
  local os
  os=$(sw_vers -productVersion)
  (( ${os%%.*} >= 14 )) || fail 'macOS 14+ required.'
  [[ $(uname -m) == arm64 || $(uname -m) == x86_64 ]] || fail 'Unsupported architecture.'
}
# Validate the same bounded, local photo and motif contract as the app.
check_look(){
  local dir="$1" f meta typ w h
  [[ -n "$dir" && -d "$dir" && ! -L "$dir" && ! -L "$dir/Theme.json" && ! -L "$dir/Backgrounds" ]] || fail 'Invalid theme directory.'
  if [[ ! -e "$dir/Theme.json" ]];then
    [[ ! -e "$dir/Backgrounds" && "$2" == optional ]] || fail 'Provide Theme.json.'
    return 0
  fi
  [[ -s "$dir/Theme.json" && -f "$dir/Theme.json" && $(stat -f %z "$dir/Theme.json") -le 65536 ]] || fail 'Check Theme.json size.'
  [[ ! -e "$dir/Backgrounds" || -d "$dir/Backgrounds" ]] || fail 'Expected a local Backgrounds directory.'
  local -a names=() files=("$dir"/Backgrounds/*(ND))
  (( $#files <= 9 )) || fail 'Too many background photos.'
  for f in "$files[@]";do
    [[ -f "$f" && ! -L "$f" && -s "$f" && "${f:t}" =~ '^[a-zA-Z0-9_-]{1,64}\.(jpeg|jpg|png|heic|webp)$' ]] || fail 'Use regular local photos only.'
    (( $(stat -f %z "$f") <= 12582912 )) || fail '12 MiB maximum per photo.'
    names+=("${f:t}")
  done
  osascript -l JavaScript "$here/plan.js" theme "$dir/Theme.json" "${names[@]}" >/dev/null || fail 'Invalid style or photo list.'
  for f in "$files[@]";do
    meta=$(LC_ALL=C sips -g format -g pixelWidth -g pixelHeight "$f" 2>/dev/null) || fail 'Unable to read a background photo.'
    typ=$(awk '/^  format:/{print $2}' <<<"$meta")
    w=$(awk '/^  pixelWidth:/{print $2}' <<<"$meta")
    h=$(awk '/^  pixelHeight:/{print $2}' <<<"$meta")
    [[ "$typ" =~ '^(jpeg|png|heic|webp)$' && "$w" == <-> && "$h" == <-> ]] || fail 'Unsupported photo format.'
    (( w >= 1 && h >= 1 && w <= 16000 && h <= 16000 && w*h <= 48000000 )) || fail 'Photo exceeds pixel limits.'
  done
}
copy_look(){
  local src="$1" dst="$2" f
  check_look "$src" optional
  if [[ -f "$src/Theme.json" ]];then
    cp -X "$src/Theme.json" "$dst/Theme.json"
    if [[ -d "$src/Backgrounds" ]];then
      mkdir -m 700 "$dst/Backgrounds"
      for f in "$src"/Backgrounds/*(N);do cp -X "$f" "$dst/Backgrounds/";done
    fi
    check_look "$dst" required
  fi
}
effective_look(){
  local base="$1" id=base
  [[ ! -L "$base/Look.json" ]] || fail 'Invalid theme pointer.'
  if [[ -e "$base/Look.json" ]];then
    [[ -f "$base/Look.json" ]] || fail 'Invalid theme pointer.'
    id=$(plutil -extract current raw "$base/Look.json") || fail 'Theme pointer unreadable.'
  fi
  if [[ "$id" == base ]];then
    show "$base"
  else
    valid_id "$id"
    [[ ! -L "$base/Looks" && ! -L "$base/Looks/$id" && -d "$base/Looks/$id" ]] || fail 'No such style.'
    show "$base/Looks/$id"
  fi
}
export_look(){
  current_id
  [[ -n "$1" && ! -e "$1" && ! -L "$1" ]] || fail 'Use a new theme destination.'
  local src
  src=$(effective_look "$root/Profiles/$current")
  mkdir -m 700 "$1"
  copy_look "$src" "$1"
  [[ -f "$1/Theme.json" ]] || show '{"version":1,"widgets":{}}' > "$1/Theme.json"
  show 'Local style draft ready. Keep all images on the Mac.'
}
request_reload(){
  current_id
  local base="$root/Profiles/$current" id=$(uuidgen) temp
  [[ ! -L "$base/ReloadCards" && ! -d "$base/ReloadCards" ]] || fail 'Invalid reload path.'
  temp=$(mktemp "$base/ReloadCards.XXXXXXXX")
  show "$id" > "$temp"
  mv -f "$temp" "$base/ReloadCards"
  show "HTML reload requested: $id. Verify cardReload and visibleCards in status."
}
request_restore(){
  verify_installed
  if ! pgrep -x -u "$UID" FangDesk >/dev/null;then
    open "$app" --args --restore
  else
    current_id
    local base="$root/Profiles/$current" id=$(uuidgen) temp
    [[ -f "$base/status.json" && ! -L "$base/status.json" ]] || fail 'Open the menu in the original FangDesk desktop.'
    local pid=$(plutil -extract pid raw "$base/status.json")
    [[ "$pid" == <-> && "$(pgrep -x -u "$UID" FangDesk | grep -x "$pid")" == "$pid" &&
       "$(plutil -extract profile raw "$base/status.json")" == "$current" &&
       "$(plutil -extract version raw "$base/status.json")" == "$version" ]] || fail 'Return to the original FangDesk desktop.'
    [[ ! -L "$base/RestoreRequest" && ! -d "$base/RestoreRequest" ]] || fail 'Invalid restoration path.'
    temp=$(mktemp "$base/RestoreRequest.XXXXXXXX")
    show "$id" > "$temp"
    mv -f "$temp" "$base/RestoreRequest"
  fi
  show 'Return to the selected desktop and confirm in FangDesk. This request alone does not move any files.'
}
preview_look(){
  current_id
  [[ -n "$1" && ! -L "$1" ]] || fail 'Expected a style draft.'
  local src=${1:A} base="$root/Profiles/$current" id=$(uuidgen) temp pick="${2:-}"
  [[ -z "$pick" || "$current" == "${3:-}" ]] || fail 'Active profile changed. Read status again.'
  if [[ -n "$pick" ]];then check_look "$src" optional;else check_look "$src" required;fi
  [[ ! -L "$base/Looks" && ! -L "$base/PendingLook" && ! -d "$base/PendingLook" ]] || fail 'Invalid preview path.'
  mkdir -p "$base/Looks"
  mkdir -m 700 "$base/Looks/$id"
  local dst="$base/Looks/$id" origin=""
  copy_look "$src" "$dst"
  if [[ -n "$pick" ]];then
    if [[ -f "$src/Theme.json" ]];then origin="$src/Theme.json";fi
    osascript -l JavaScript "$here/plan.js" sky-theme "$origin" "$pick" > "$dst/Theme.json" || fail 'Could not create the preview.'
    check_look "$dst" required
  fi
  temp=$(mktemp "$base/PendingLook.XXXXXXXX")
  show "$id" > "$temp"
  mv -f "$temp" "$base/PendingLook"
  show "Preview requested: $id. Return to the chosen desktop to keep or undo it."
}
# Only the selected image is copied. Keep its source path out of JSON and receipts.
check_image(){
  local img="$1" meta typ w h
  [[ -f "$img" && ! -L "$img" && -s "$img" && $(stat -f %z "$img") -le 12582912 ]] || fail 'Use a regular local wallpaper of up to 12 MiB.'
  meta=$(LC_ALL=C sips -g format -g pixelWidth -g pixelHeight "$img" 2>/dev/null) || fail 'Unreadable wallpaper.'
  typ=$(awk '/^  format:/{print $2}' <<<"$meta")
  w=$(awk '/^  pixelWidth:/{print $2}' <<<"$meta")
  h=$(awk '/^  pixelHeight:/{print $2}' <<<"$meta")
  [[ "$typ" =~ '^(jpeg|png|heic|webp)$' && "$w" == <-> && "$h" == <-> ]] || fail 'Use JPG, PNG, HEIC or WebP.'
  (( w >= 1 && h >= 1 && w <= 16000 && h <= 16000 && w*h <= 48000000 )) || fail 'Wallpaper pixel limit exceeded.'
}
check_plan(){
  [[ -n "$1" && -d "$1" && ! -L "$1" ]] || fail 'Expected a draft directory.'
  draft=${1:A}
  [[ -f "$draft/setup.json" && ! -L "$draft/setup.json" && -d "$draft/Widgets" && ! -L "$draft/Widgets" ]] || fail 'Provide setup.json and a real Widgets/ directory.'
  local files=("$draft"/Widgets/*(ND))
  local f
  local -a names=()
  (( $#files <= 8 )) || fail 'At most eight cards.'
  for f in "$files[@]";do
    [[ -f "$f" && ! -L "$f" && "${f:t}" =~ '^[a-zA-Z0-9_-]+\.html$' && -s "$f" ]] || fail 'Use only non-empty regular HTML files, e.g. Today.html.'
    (( $(stat -f %z "$f") <= 524288 )) || fail 'Card exceeds 512 KiB.'
    LC_ALL=C grep -q '[^[:space:]]' "$f" || fail 'Empty widget source.'
    names+=("${f:t}")
    iconv -f UTF-8 -t UTF-8 "$f" >/dev/null || fail 'Use UTF-8 HTML.'
  done
  if [[ "$(plutil -extract wallpaper raw "$draft/setup.json")" == image ]];then
    check_image "$draft/Wallpaper.image"
  elif [[ -e "$draft/Wallpaper.image" || -L "$draft/Wallpaper.image" ]];then
    fail 'Unexpected wallpaper asset.'
  fi
  check_look "$draft" optional
  osascript -l JavaScript "$here/plan.js" "$draft/setup.json" "${names[@]}" || fail 'Invalid plan. Nothing installed.'
}
new_stage(){
  stage=$(mktemp -d "${TMPDIR:-/tmp}/FangDesk.XXXXXXXX") || fail 'Unable to stage.'
}
fetch(){
  curl -q --fail --location --proto '=https' --proto-redir '=https' --max-time 120 --retry 2 -sS "$1" -o "$2"
}
# Resolve only fixed, checksum-pinned HTML. The agent passes values in a local JSON file.
# No data, personal title or path is placed in a request or shell argument.
prepare_cards(){
  local intent="$1" dest="$2" selected name digest source target
  selected=$(osascript -l JavaScript "$here/plan.js" templates "$intent") || fail 'Check template data.'
  [[ -n "$selected" ]] || return 0
  for name in ${=selected};do
    case "$name" in
      CallHome) digest=4533e6e676dba3bf5ce78863cf3f4729b1864354466e3bf0d2c0cb2642022608;;
      Letter) digest=21fdec4ffe6e070ed915423dd0181e4826cc92e9c92da8d71564adb5cd35bc96;;
      NextTrain) digest=a501c254ccdf965f7ed1912c5b49aa77715b65b535585525ee35f4a771a8cf4f;;
      Pack) digest=693fbbe07ee7625fe9c7ac66362d421b9046aed1c4b74d0bd22a828eea9c884b;;
      *) fail 'Unknown template.';;
    esac
    target="$dest/Widgets/$name.html"
    [[ -d "$dest/Widgets" && ! -L "$dest/Widgets" && ! -e "$target" && ! -L "$target" ]] || fail 'Existing card left unchanged.'
    source="$here/../Example/$name.html"
    if [[ ! -f "$source" || -L "$source" ]];then
      new_stage
      source="$stage/$name.html"
      fetch "https://raw.githubusercontent.com/$owner/$project/v$version/Example/$name.html" "$source" || fail 'Cannot download the requested example.'
    fi
    [[ $(shasum -a 256 "$source" | awk '{print $1}') == "$digest" ]] || fail 'Card checksum mismatch.'
    (setopt noclobber; osascript -l JavaScript "$here/plan.js" fill-card "$intent" "$name" "$source" > "$target") || fail 'Could not fill card.'
  done
}
verify_app(){
  local bundle="$1"
  [[ -d "$bundle" && ! -L "$bundle" && ! -L "$bundle/Contents" && ! -L "$bundle/Contents/MacOS/FangDesk" ]] || fail 'Invalid app.'
  codesign --verify --strict "$bundle" || fail 'Signature integrity check failed.'
  [[ $(plutil -extract CFBundleIdentifier raw "$bundle/Contents/Info.plist") == com.afangteam.FangDesk.series7 &&
     $(plutil -extract CFBundleShortVersionString raw "$bundle/Contents/Info.plist") == "$version" ]] || fail 'Unexpected app identifier or version.'
}
download(){
  new_stage
  fetch "$base/$asset.sha256" "$stage/digest"
  fetch "$base/$asset" "$stage/$asset"
  local digest
  digest=$(awk 'NR==1{print $1}' "$stage/digest")
  [[ "$digest" =~ '^[0-9a-f]{64}$' ]] || fail 'Malformed SHA-256.'
  [[ $(shasum -a 256 "$stage/$asset" | awk '{print $1}') == "$digest" ]] || fail 'SHA-256 mismatch.'
  if fetch "https://api.github.com/repos/$owner/$project/releases/tags/v$version" "$stage/release.json";then
    local upstream
    upstream=$(osascript -l JavaScript - "$stage/release.json" "$asset" <<'JS'
ObjC.import("Foundation");
function run(a){
  const r=JSON.parse(ObjC.unwrap($.NSString.stringWithContentsOfFileEncodingError(a[0],$.NSUTF8StringEncoding,null)));
  const file=r.assets.filter(f=>f.name===a[1] && f.state==="uploaded");
  if(file.length!==1 || r.draft)throw Error("Missing release asset");
  return file[0].digest || "unavailable";
}
JS
    ) || fail 'Invalid release metadata.'
    [[ "$upstream" == "sha256:$digest" || "$upstream" == unavailable ]] || fail 'GitHub asset digest mismatch.'
    if [[ "$upstream" == unavailable ]]; then show 'GitHub API did not return a digest. Checked the release checksum only.';fi
  else
    show 'GitHub API unavailable. Checked the release checksum only.'
  fi
  ditto -x -k "$stage/$asset" "$stage/unpacked"
  verified="$stage/unpacked/FangDesk.app"
  verify_app "$verified"
  # Preserve normal macOS first-open checks for a command-line download.
  if ! xattr -p com.apple.quarantine "$verified" >/dev/null 2>&1;then
    osascript -l JavaScript - "$verified" "$repository" "$base/$asset" <<'JS'
ObjC.import("Foundation");ObjC.import("CoreServices");
function run(a){
 const attr=$.NSMutableDictionary.alloc.init;
 attr.setObjectForKey($.kLSQuarantineTypeWebDownload,$.kLSQuarantineTypeKey);
 attr.setObjectForKey($.NSURL.URLWithString(a[1]),$.kLSQuarantineOriginURLKey);
 attr.setObjectForKey($.NSURL.URLWithString(a[2]),$.kLSQuarantineDataURLKey);
 if (!$.NSURL.fileURLWithPath(a[0]).setResourceValueForKeyError(attr,$.NSURLQuarantinePropertiesKey,null))
   throw Error("Cannot mark web download");
}
JS
  fi
  xattr -p com.apple.quarantine "$verified" >/dev/null || fail "Missing download metadata."
  verify_app "$verified"
  show "Verified test build $version · SHA-256 $digest"
  show "Staged in $stage (not launched)."
}
not_running(){
  if pgrep -u "$UID" -x FangDesk >/dev/null; then
    fail 'Quit FangDesk in the menu bar before changing profiles.'
  else
    [[ $? -eq 1 ]] || fail 'Cannot check whether FangDesk is running. Run the installer in a permitted local session.'
  fi
}
valid_id(){
  [[ "$1" =~ '^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}$' ]] || fail 'Invalid profile ID.'
}
safe_root(){
  [[ ! -L "${root:h}" && ! -L "$root" && ! -L "$root/Profiles" && ! -L "$root/Current" && ! -d "$root/Current" ]] || fail 'Unexpected profile path.'
}
current_id(){
  safe_root
  [[ -f "$root/Current" ]] || fail "No current profile."
  current=$(<"$root/Current")
  valid_id "$current"
  [[ ! -L "$root/Profiles/$current" && -d "$root/Profiles/$current" ]] || fail 'Missing profile.'
}
activate(){
  safe_root
  valid_id "$1"
  check_plan "$root/Profiles/$1"
  if [[ -f "$root/Current" ]];then
    current_id;show "Previous profile (rollback): $current"
  fi
  local pointer
  pointer=$(mktemp "$root/Current.XXXXXXXX")
  print -r -- "$1" >"$pointer"
  mv -f "$pointer" "$root/Current"
  show "Active profile: $1"
  show 'Start via Finder or setup.zsh start. Stop for any macOS security prompt.'
}
verify_installed(){
  safe_root
  verify_app "$app"
  [[ -f "$root/verified.0.9.bin.sha256" && ! -L "$root/verified.0.9.bin.sha256" ]] || fail 'Existing installation has no verification record. No changes made.'
  [[ $(<"$root/verified.0.9.bin.sha256") == "$(shasum -a 256 "$app/Contents/MacOS/FangDesk" | awk '{print $1}')" ]] || fail 'Installed binary changed. No replacement made.'
}
# A viewer can switch the wallpaper in the app after the profile was installed.
# Only this small preference is inherited from a same-profile receipt, never its liveness.
latest_wall(){
  local p="$root/Profiles/$current" selected=""
  if [[ -f "$p/status.json" && ! -L "$p/status.json" &&
        "$(plutil -extract profile raw "$p/status.json" 2>/dev/null)" == "$current" &&
        "$(plutil -extract version raw "$p/status.json" 2>/dev/null)" == "$version" ]];then
    selected=$(plutil -extract wallpaper raw "$p/status.json" 2>/dev/null || true)
  fi
  case "$selected" in
    keep|mountain|image) show "$selected";;
    *) plutil -extract wallpaper raw "$p/setup.json";;
  esac
}
summary(){
  safe_root
  if [[ ! -e "$root/Current" ]]; then show '{"new":true}';return;fi
  current_id
  local p="$root/Profiles/$current/setup.json"
  [[ -f "$p" && ! -L "$p" ]] || fail 'Invalid plan.'
  osascript -l JavaScript "$here/plan.js" summary "$p" "$(latest_wall)"
}
interview(){
  safe_root
  local prior="" placement=""
  if [[ -f "$root/Current" ]];then
    current_id
    prior=$(latest_wall)
    placement=$(plutil -extract workspace raw "$root/Profiles/$current/setup.json" 2>/dev/null || true)
  fi
  [[ "$3" == auto || "$3" == present || "$3" == clear ]] || fail 'Use auto, present or clear.'
  osascript -l JavaScript "$here/choose.js" "$1" "$2" "$prior" "$3" "$placement"
}
survey(){
  [[ "$1" == "--counts-only" ]] || fail 'First ask for permission to count top-level desktop types.'
  local desk="$HOME/Desktop" f
  [[ -d "$desk" && ! -L "$desk" && -r "$desk" ]] || fail 'No readable local Desktop.'
  /bin/ls -A "$desk" >/dev/null || fail 'Desktop unavailable. Do not request additional access.'
  integer media=0 work=0 photos=0 docs=0 directories=0
  for f in "$desk"/*(N/);do
    [[ ! -L "$f" && "${f:t}" != '~'* ]] || continue
    case "${f:e:l}" in
      app|download|bundle|framework|plugin|pkg|fcpbundle|photoslibrary|xcodeproj|xcworkspace|appdownload|sparsebundle|partial|icloud) continue;;
    esac
    ((++directories))
  done
  for f in "$desk"/*(N.);do
    [[ ! -x "$f" && ! -L "$f" && "${f:t}" != '~'* ]] || continue
    case "${f:e:l}" in
      download|partial|icloud|filepart|crdownload|part|tmp|app|alias|dmg|pkg|command|sh|zsh|p12|pem|keychain-db|keychain|lock|exe|pkgpart|p8|pfx|mobileprovision|cer|crt|kdbx|ovpn|keyfile|torrent|opdownload) continue;;
      mov|m4v|mp4|mxf|mkv|avi|mp3|aac|m4a|wav|aiff|flac|braw|fcpxml) ((++media));;
      stl|stp|step|obj|3mf|blend|sketch|psd|ai|swift|py|js|tsx|html|css|zip|dwg) ((++work));;
      png|jpg|jpeg|heic|gif|svg|tif|tiff|webp|avif|webloc|dng|cr3) ((++photos));;
      *) ((++docs));;
    esac
  done
  show "{\"media\":$media,\"projects\":$work,\"images\":$photos,\"other\":$docs,\"folders\":$directories}"
}
prepare(){
  safe_root
  local intent="$1" dst="$2" fresh="$3" base="" f
  [[ -f "$intent" && ! -L "$intent" ]] || fail 'Expected local choices JSON.'
  [[ -n "$dst" && ! -e "$dst" && ! -L "$dst" ]] || fail 'Choose a new draft folder.'
  intent=${intent:A}
  dst=${dst:A}
  if [[ -e "$root/Current" && "$fresh" == no ]];then
    current_id
    base="$root/Profiles/$current"
    check_plan "$base" >/dev/null
  fi
  local data layout="" img="$4" wall
  if [[ -n "$base" ]];then
    if [[ -f "$base/status.json" && ! -L "$base/status.json" ]];then
      layout=$(osascript -l JavaScript "$here/plan.js" layout-inherit "$base/status.json" "$base/setup.json" "$version" "$current") || fail 'Cannot inherit active layout.'
    fi
    data=$(osascript -l JavaScript "$here/plan.js" make "$intent" "$base/setup.json" "$(latest_wall)" "$layout") || fail 'Could not extend the plan.'
  else
    data=$(osascript -l JavaScript "$here/plan.js" make "$intent") || fail 'Check the plan before creating any files.'
  fi
  wall=$(plutil -extract wallpaper raw -o - - <<<"$data")
  if [[ "$wall" == image ]];then
    if [[ -z "$img" && -n "$base" && -f "$base/Wallpaper.image" && "$(plutil -extract scope raw "$intent" 2>/dev/null || true)" != all ]];then img="$base/Wallpaper.image";fi
    if [[ -z "$img" ]];then
      img=$(osascript -l JavaScript "$here/choose.js" pick "${LANG:-zh}") || fail 'Image picker unavailable.'
      [[ -n "$img" ]] || fail 'Image selection cancelled. No draft created.'
    fi
    check_image "$img"
  elif [[ -n "$img" ]];then fail 'A source photo needs wallpaper=image.';fi
  mkdir -m 700 "$dst" "$dst/Widgets"
  if [[ "$wall" == image ]];then cp -X "$img" "$dst/Wallpaper.image";check_image "$dst/Wallpaper.image";fi
  print -r -- "$data" > "$dst/setup.json"
  local request=$(plutil -extract scope raw "$intent" 2>/dev/null || print -r -- all)
  if [[ -n "$base" ]];then
    print -r -- "$current" > "$dst/BasedOn"
    if [[ "$request" == all || "$request" == folders ]];then print -r -- review > "$dst/ReviewFolders";fi
    copy_look "$(effective_look "$base")" "$dst"
    for f in "$base"/Widgets/*.html(N); do cp -X "$f" "$dst/Widgets/";done
  fi
  if plutil -extract cards json -o - "$intent" >/dev/null 2>&1;then prepare_cards "$intent" "$dst";fi
  if [[ ! -f "$dst/Theme.json" ]];then
    local look
    look=$(osascript -l JavaScript "$here/plan.js" palette "$intent")
    if [[ -n "$look" ]];then show "$look" > "$dst/Theme.json";fi
  fi
  osascript -l JavaScript "$here/plan.js" summary "$dst/setup.json" "" "$request"
}
carry(){
  local src="$1" dst="$2"
  if [[ -f "$src/goals.json" && ! -L "$src/goals.json" ]];then
    osascript -l JavaScript "$here/plan.js" inherit "$src/setup.json" "$dst/setup.json" "$src/goals.json" > "$dst/goals.json"
  fi
  if [[ -f "$src/Album.plist" && ! -L "$src/Album.plist" ]];then
    cp -X "$src/Album.plist" "$dst/"
  fi
  print -r -- "$current" > "$dst/BasedOn"
}

# Optional, viewer-approved transfer. Never import code, personal images or
# project permissions from an older series. New keywords come from this setup.
retain_goals(){
  safe_root
  local old="${root:h}" source prior dest temp
  case "$1" in
    0.2) ;;
    0.3) old="$old/Series3";;
    0.4) old="$old/Series4";;
    0.5) old="$old/Series5";;
    0.6) old="$old/Series6";;
    *) fail 'Expected 0.2, 0.3, 0.4, 0.5 or 0.6.';;
  esac
  check_plan "$2" >/dev/null
  [[ ! -e "$draft/BasedOn" && ! -L "$draft/BasedOn" ]] || fail 'Use an independent draft.'
  [[ -d "$old" && ! -L "$old" && -d "$old/Profiles" && ! -L "$old/Profiles" &&
    -f "$old/Current" && ! -L "$old/Current" && $(stat -f %z "$old/Current") -le 80 ]] || fail 'Old profile unavailable.'
  prior=$(<"$old/Current")
  valid_id "$prior"
  source="$old/Profiles/$prior"
  dest="$draft/KeptGoals.json"
  [[ -d "$source" && ! -L "$source" && -f "$source/goals.json" && ! -L "$source/goals.json" &&
    ! -e "$dest" && ! -L "$dest" ]] || fail 'No safe previous goals or destination.'
  temp=$(mktemp "$draft/Transfer.XXXXXXXX")
  osascript -l JavaScript "$here/plan.js" retain-goals "$source/goals.json" "$draft/setup.json" > "$temp" || fail 'Cannot retain previous goals.'
  mv -n "$temp" "$dest"
  [[ ! -e "$temp" ]] || fail 'Transfer conflict.'
  show 'Copied prior wishes and completion counts to the new draft, with the new keywords. No older files changed.'
}
same_look(){
  local incoming="$1" live="$2"
  if [[ ! -f "$live/Theme.json" && ! -f "$incoming/Theme.json" ]];then return 0;fi
  [[ -f "$live/Theme.json" && -f "$incoming/Theme.json" ]] || return 1
  cmp -s "$incoming/Theme.json" "$live/Theme.json" || return 1
  if [[ ! -e "$live/Backgrounds" && ! -e "$incoming/Backgrounds" ]];then return 0;fi
  diff -qr "$incoming/Backgrounds" "$live/Backgrounds" >/dev/null
}
install_config(){
  safe_root
  check_plan "$1"
  not_running
  local prior="" keep=""
  if [[ -e "$draft/KeptGoals.json" || -L "$draft/KeptGoals.json" ]];then
    [[ ! -e "$draft/BasedOn" && ! -L "$draft/BasedOn" && -f "$draft/KeptGoals.json" && ! -L "$draft/KeptGoals.json" ]] || fail 'Conflicting goals sources.'
    keep=$(osascript -l JavaScript "$here/plan.js" retain-goals "$draft/KeptGoals.json" "$draft/setup.json") || fail 'Invalid saved goals.'
  fi
  if [[ -e "$draft/BasedOn" || -L "$draft/BasedOn" ]];then
    [[ -f "$draft/BasedOn" && ! -L "$draft/BasedOn" ]] || fail 'Invalid previous profile.'
    current_id
    [[ $(<"$draft/BasedOn") == "$current" ]] || fail 'Profile changed. Rebuild from the current profile.'
    prior="$root/Profiles/$current"
    local next="$draft"
    check_plan "$prior" >/dev/null
    draft="$next"
  fi
  [[ ! -L "$HOME/Applications" ]] || fail "Use a regular Applications directory."
  if [[ -e "$app" || -L "$app" ]];then
    verify_installed
    show 'Existing matching build found. No application replacement.'
    if [[ -n "$prior" && ! -e "$draft/ReviewFolders" && ! -e "$draft/Wallpaper.image" && "$(latest_wall)" == "$(plutil -extract wallpaper raw "$draft/setup.json")" ]] && same_look "$draft" "$(effective_look "$prior")" && cmp -s "$draft/setup.json" "$prior/setup.json" && diff -qr "$draft/Widgets" "$prior/Widgets" >/dev/null;then
      show "Unchanged. Active profile: $current";return
    fi
  else
    download
    mkdir -p "$HOME/Applications"
    [[ ! -e "$app" && ! -L "$app" ]] || fail 'Existing app appeared, stopped.'
    mv -n "$verified" "$app"
    [[ ! -e "$verified" ]] || fail "Installation conflict."
    verify_app "$app"
    xattr -p com.apple.quarantine "$app" >/dev/null || fail 'Missing download metadata.'
    mkdir -p "$root"
    local receipt
    [[ ! -L "$root/verified.0.9.bin.sha256" && ! -d "$root/verified.0.9.bin.sha256" ]] || fail 'Unexpected verification record.'
    receipt=$(mktemp "$root/verified.XXXXXXXX")
    shasum -a 256 "$app/Contents/MacOS/FangDesk" | awk '{print $1}' > "$receipt"
    mv -f "$receipt" "$root/verified.0.9.bin.sha256"
  fi
  local id
  id=$(uuidgen)
  valid_id "$id"
  local dst="$root/Profiles/$id"
  mkdir -p "$root/Profiles"
  mkdir -m 700 "$dst" "$dst/Widgets"
  cp "$draft/setup.json" "$dst/"
  if [[ -f "$draft/Wallpaper.image" ]];then cp -X "$draft/Wallpaper.image" "$dst/Wallpaper.image";fi
  copy_look "$draft" "$dst"
  if [[ -f "$root/Current" ]];then current_id;show "$current" > "$dst/Previous";else show none > "$dst/Previous";fi
  local f
  for f in "$draft"/Widgets/*.html(N);do cp "$f" "$dst/Widgets/";done
  if [[ -n "$prior" ]];then
    carry "$prior" "$dst"
    if [[ -f "$draft/ReviewFolders" && ! -L "$draft/ReviewFolders" ]];then print -r -- review > "$dst/ReviewFolders";fi
  fi
  if [[ -n "$keep" ]];then show "$keep" > "$dst/goals.json";fi
  activate "$id"
}
read_status(){
  current_id
  local record="$root/Profiles/$current/status.json"
  [[ -f "$record" && ! -L "$record" ]] || fail 'No app receipt yet. Check the macOS prompt.'
  cat "$record";echo
  [[ "$(plutil -extract profile raw "$record")" == "$current" && "$(plutil -extract version raw "$record")" == "$version" ]] || fail 'Wrong session or version.'
  local pid=$(plutil -extract pid raw "$record")
  [[ "$pid" == <-> && "$(pgrep -x -u "$UID" FangDesk | grep -x "$pid")" == "$pid" ]] || fail 'No live FangDesk process for this receipt.'
  local stamp=$(plutil -extract timestamp raw "$record")
  [[ "$stamp" == <-> ]] || fail 'Invalid receipt time.'
  local age=$(($(date +%s) - stamp))
  (( age >= 0 && age <= 35 )) || fail 'Stale receipt.'
  local state=$(plutil -extract status raw "$record")
  if [[ "${1:-}" == layout ]];then
    [[ "$state" == ready || "$state" == attention ]] || fail 'Return to the active FangDesk desktop first.'
    return
  fi
  [[ "$state" == ready || ("${1:-}" == sky && "$state" == preview) ]] || fail 'Not ready yet. Inspect status.'
}
# Use the live preview as the base. An agent changing the sky never needs to
# read a photo, rebuild a card or overwrite an accepted revision.
choose_sky(){
  current_id
  local live style base="$root/Profiles/$current" src
  live=$(read_status sky) || fail 'A current, visible FangDesk preview or desktop is required.'
  style=$(osascript -l JavaScript "$here/plan.js" sky-choice "$live" "$1") || fail 'Check the current skyChoices.'
  src="$base"
  if [[ "$style" != base ]];then
    valid_id "$style"
    [[ -d "$base/Looks" && ! -L "$base/Looks" ]] || fail 'Missing theme revision.'
    src="$base/Looks/$style"
  fi
  preview_look "$src" "$1" "$current"
}
window_fingerprint(){
  printf '%s' "$1" | shasum -a 256 | awk '{ print $1 }'
}
inspect_desktop(){
  local result ids
  result=$(osascript -l JavaScript "$here/choose.js" inspect) || fail 'Cannot inspect visible geometry.'
  if ids=$(plutil -extract windowSet raw -o - - <<<"$result" 2>/dev/null);then
    plutil -replace windowSet -string "$(window_fingerprint "$ids")" -o - - <<<"$result" | plutil -convert json -o - -
    echo
  else
    show "$result"
  fi
}
widget_crops(){
  [[ "$1" == --approved && -n "$2" && ! -e "$2" && ! -L "$2" ]] || fail 'Specific viewer permission and a new private local directory required.'
  [[ -n "$3" && -f "$3" && ! -L "$3" && -s "$3" && $(stat -f %z "$3") -le 65536 ]] || fail 'Supply the relevant pre-consent inspection file.'
  local ids now n=0 w snapshot expected
  snapshot=$(<"$3")
  expected=$(plutil -extract windowSet raw -o - - <<<"$snapshot") || fail 'No whole visible widget set in this inspection.'
  [[ "$expected" =~ '^[a-f0-9]{64}$' ]] || fail 'Invalid window set.'
  ids=$(osascript -l JavaScript "$here/choose.js" crop-ids "$snapshot") || fail 'No capture. Request supplied crops or protected areas instead.'
  [[ -n "$ids" && "$(window_fingerprint "$ids")" == "$expected" ]] || fail 'Window identities changed since approval. No capture.'
  mkdir -m 700 "$2"
  for w in ${=ids}; do
    [[ "$w" == <-> && "$w" -gt 0 ]] || fail 'Unexpected window.'
    now=$(osascript -l JavaScript "$here/choose.js" crop-ids "$snapshot")
    [[ "$now" == "$ids" ]] || fail 'Native windows changed. Do not use the crops.'
    ((++n))
    /usr/sbin/screencapture -xo -l "$w" "$2/$n.png" || fail 'No capture. Request a screenshot or reserved space.'
  done
  show "$n private native widget crops only. Do not publish them."
}
layout_request(){
  current_id
  local plan="$root/Profiles/$current" id=$(uuidgen) temp data live
  live=$(read_status layout) || fail 'Return to a running FangDesk desktop.'
  if [[ -z "$1" ]];then plutil -extract layout json -o - - <<<"$live";return;fi
  [[ "$1" == reset || "$1" == undo || ( -f "$1" && ! -L "$1" ) ]] || fail 'Use a local JSON file, reset, or undo.'
  [[ -f "$plan/setup.json" && ! -L "$plan/setup.json" && ! -d "$plan/LayoutRequest.json" && ! -L "$plan/LayoutRequest.json" ]] || fail 'Invalid layout path.'
  data=$(osascript -l JavaScript "$here/plan.js" layout-request "$plan/setup.json" "$id" "$current" "$1") || fail 'Invalid layout.'
  temp=$(mktemp "$plan/Request.XXXXXXXX")
  show "$data" > "$temp"
  [[ "$(<"$root/Current")" == "$current" ]] || fail 'Active profile changed.'
  mv -f "$temp" "$plan/LayoutRequest.json"
  show "Layout requested: $id. Verify layout.revision, state and overlapCount in status."
}
system_check
case "${1:-}" in
 summary) summary;;
 catalog) osascript -l JavaScript "$here/plan.js" catalog;;
 ask) interview "${2:-zh}" "${3:-all}" "${4:-auto}";;
 inspect) inspect_desktop;;
 crops) widget_crops "${2:-}" "${3:-}" "${4:-}";;
 layout) layout_request "${2:-}";;
 scene) [[ "$#" == 2 && "$2" == --landscape-only ]] || fail 'Ask before sharing landscape words with the agent.'
        osascript -l JavaScript "$here/plan.js" scene 2>/dev/null || show '{"landscape":[]}';;
 survey) survey "${2:-}";;
 prepare) prepare "${2:-}" "${3:-}" no "${4:-}";;
 fresh) prepare "${2:-}" "${3:-}" yes "${4:-}";;
 validate) check_plan "${2:-}";;
 retain-goals) retain_goals "${2:-}" "${3:-}";;
 verify) download;;
 install) install_config "${2:-}";;
 activate) not_running;activate "${2:-}";;
 start) current_id;verify_installed;not_running
        case "${2:-}" in
          "") open "$app";;
          here) open "$app" --args --here;;
          *) fail 'Start normally, or use here only from an already selected regular desktop.';;
        esac;;
 status) read_status;;
 restore) [[ $# == 1 ]] || fail 'Use restore without arguments.'; request_restore;;
 sky) [[ $# == 2 ]] || fail 'Pass auto or one name from skyChoices.';choose_sky "$2";;
 reload) request_reload;;
 style) preview_look "${2:-}";;
 export-style) export_look "${2:-}";;
 validate-style) check_look "${2:-}" required;show 'Theme OK';;
 *) fail 'summary | catalog | inspect | ask zh|en [all|folders|widgets|surprise] [auto|present|clear] | crops --approved NEW_DIR INSPECTION_JSON | layout [FILE|reset|undo] | scene --landscape-only | survey --counts-only | prepare|fresh CHOICES DRAFT [IMAGE] | validate DRAFT | retain-goals 0.2|0.3|0.4|0.5|0.6 DRAFT | verify | install DRAFT | activate UUID | start [here] | status | restore | sky MOTIF | reload | export-style NEW_DIR | validate-style DIR | style DIR';;
esac
