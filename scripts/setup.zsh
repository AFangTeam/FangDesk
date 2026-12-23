#!/bin/zsh -f
# Viewer installer. No developer tools, administrator privileges or Git required.
emulate -LR zsh
set -eu
setopt pipefail
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
readonly here=${0:A:h}
readonly version=0.3.0
readonly owner=AFangTeam
readonly repository="https://github.com/$owner/FangDesk"
readonly asset="FangDesk-$version-macOS.zip"
readonly base="$repository/releases/download/v$version"
readonly root="$HOME/Library/Application Support/FangDesk/Series3"
readonly app="$HOME/Applications/FangDesk 0.3.app"
fail(){ print -ru2 -- "$*";exit 1; }
show(){ print -r -- "$*"; }
system_check(){
  (( EUID != 0 )) || fail 'Run as the logged-in viewer, not as root.'
  local os
  os=$(sw_vers -productVersion)
  (( ${os%%.*} >= 14 )) || fail 'macOS 14+ required.'
  [[ $(uname -m) == arm64 || $(uname -m) == x86_64 ]] || fail 'Unsupported architecture.'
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
  osascript -l JavaScript "$here/plan.js" "$draft/setup.json" "${names[@]}" || fail 'Invalid plan. Nothing installed.'
}
new_stage(){
  stage=$(mktemp -d "${TMPDIR:-/tmp}/FangDesk.XXXXXXXX") || fail 'Unable to stage.'
}
fetch(){
  curl -q --fail --location --proto '=https' --proto-redir '=https' --max-time 120 --retry 2 -sS "$1" -o "$2"
}
verify_app(){
  local bundle="$1"
  [[ -d "$bundle" && ! -L "$bundle" && ! -L "$bundle/Contents" && ! -L "$bundle/Contents/MacOS/FangDesk" ]] || fail 'Invalid app.'
  codesign --verify --strict "$bundle" || fail 'Signature integrity check failed.'
  [[ $(plutil -extract CFBundleIdentifier raw "$bundle/Contents/Info.plist") == com.afangteam.FangDesk.series3 &&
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
  if fetch "https://api.github.com/repos/$owner/FangDesk/releases/tags/v$version" "$stage/release.json";then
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
  [[ -f "$root/verified.bin.sha256" && ! -L "$root/verified.bin.sha256" ]] || fail 'Existing installation has no verification record. No changes made.'
  [[ $(<"$root/verified.bin.sha256") == "$(shasum -a 256 "$app/Contents/MacOS/FangDesk" | awk '{print $1}')" ]] || fail 'Installed binary changed. No replacement made.'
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
    keep|mountain) show "$selected";;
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
  local prior=""
  if [[ -f "$root/Current" ]];then
    current_id
    prior=$(latest_wall)
  fi
  osascript -l JavaScript "$here/choose.js" "$1" "$2" "$prior"
}
survey(){
  [[ "$1" == "--counts-only" ]] || fail 'First ask for permission to count top-level desktop types.'
  local desk="$HOME/Desktop" f
  [[ -d "$desk" && ! -L "$desk" && -r "$desk" ]] || fail 'No readable local Desktop.'
  /bin/ls -A "$desk" >/dev/null || fail 'Desktop unavailable. Do not request additional access.'
  integer media=0 work=0 photos=0 docs=0
  for f in "$desk"/*(N.);do
    [[ ! -x "$f" && ! -L "$f" && "${f:t}" != '~'* ]] || continue
    case "${f:e:l}" in
      download|partial|icloud|filepart|crdownload|part|tmp|app|alias|dmg|pkg|command|sh|zsh|p12|pem|keychain-db|keychain|lock|exe|pkgpart) continue;;
      mov|m4v|mp4|mxf|mkv|avi|mp3|aac|m4a|wav|aiff|flac|braw|fcpxml) ((++media));;
      stl|stp|step|obj|3mf|blend|sketch|psd|ai|swift|py|js|tsx|html|css|zip|dwg) ((++work));;
      png|jpg|jpeg|heic|gif|svg|tif|tiff|webp|avif|webloc|dng|cr3) ((++photos));;
      *) ((++docs));;
    esac
  done
  show "{\"media\":$media,\"projects\":$work,\"images\":$photos,\"other\":$docs}"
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
  local data
  if [[ -n "$base" ]];then
    data=$(osascript -l JavaScript "$here/plan.js" make "$intent" "$base/setup.json" "$(latest_wall)") || fail 'Could not extend the plan.'
  else
    data=$(osascript -l JavaScript "$here/plan.js" make "$intent") || fail 'Check the plan before creating any files.'
  fi
  mkdir -m 700 "$dst" "$dst/Widgets"
  print -r -- "$data" > "$dst/setup.json"
  if [[ -n "$base" ]];then
    print -r -- "$current" > "$dst/BasedOn"
    for f in "$base"/Widgets/*.html(N); do cp -X "$f" "$dst/Widgets/";done
  fi
  osascript -l JavaScript "$here/plan.js" summary "$dst/setup.json"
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

install_config(){
  safe_root
  check_plan "$1"
  not_running
  local prior=""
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
    if [[ -n "$prior" && "$(latest_wall)" == "$(plutil -extract wallpaper raw "$draft/setup.json")" ]] && cmp -s "$draft/setup.json" "$prior/setup.json" && diff -qr "$draft/Widgets" "$prior/Widgets" >/dev/null;then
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
    [[ ! -L "$root/verified.bin.sha256" && ! -d "$root/verified.bin.sha256" ]] || fail 'Unexpected verification record.'
    receipt=$(mktemp "$root/verified.XXXXXXXX")
    shasum -a 256 "$app/Contents/MacOS/FangDesk" | awk '{print $1}' > "$receipt"
    mv -f "$receipt" "$root/verified.bin.sha256"
  fi
  local id
  id=$(uuidgen)
  valid_id "$id"
  local dst="$root/Profiles/$id"
  mkdir -p "$root/Profiles"
  mkdir -m 700 "$dst" "$dst/Widgets"
  cp "$draft/setup.json" "$dst/"
  local f
  for f in "$draft"/Widgets/*.html(N);do cp "$f" "$dst/Widgets/";done
  if [[ -n "$prior" ]];then carry "$prior" "$dst";fi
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
  [[ "$(plutil -extract status raw "$record")" == ready ]] || fail 'Not ready yet. Inspect status.'
}
system_check
case "${1:-}" in
 summary) summary;;
 ask) interview "${2:-zh}" "${3:-all}";;
 scene) [[ "$#" == 2 && "$2" == --landscape-only ]] || fail 'Ask before sharing landscape words with the agent.'
        osascript -l JavaScript "$here/plan.js" scene 2>/dev/null || show '{"landscape":[]}';;
 survey) survey "${2:-}";;
 prepare) prepare "${2:-}" "${3:-}" no;;
 fresh) prepare "${2:-}" "${3:-}" yes;;
 validate) check_plan "${2:-}";;
 verify) download;;
 install) install_config "${2:-}";;
 activate) not_running;activate "${2:-}";;
 start) current_id;verify_installed;not_running;open "$app";;
 status) read_status;;
 reload) current_id;osascript -l JavaScript -e 'ObjC.import("Foundation");$.NSDistributedNotificationCenter.defaultCenter.postNotificationNameObjectUserInfoDeliverImmediately($("com.afangteam.FangDesk.series3.refresh"),null,null,true)' ;;
 *) fail 'summary | ask zh|en [all|folders|widgets|surprise] | scene --landscape-only | survey --counts-only | prepare|fresh CHOICES DRAFT | validate DRAFT | verify | install DRAFT | activate UUID | start | status | reload';;
esac
