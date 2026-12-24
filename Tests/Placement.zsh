#!/bin/zsh -f
# All installer fixtures live in a synthetic HOME. No screenshot or app-control commands.
emulate -LR zsh
set -eu
setopt pipefail
umask 077
cd "${0:A:h:h}"
mkdir -p .build
export HOME=$(mktemp -d "$PWD/.build/layout.XXXXXXXX")
export CFFIXED_USER_HOME="$HOME"
function desk { /bin/zsh -f scripts/setup.zsh "$@" }
function refuse { if "$@" > "$HOME/negative" 2>&1;then echo "Unexpected acceptance";exit 3;fi }
refuse desk crops
refuse desk crops --approved "$HOME"
refuse desk crops --approved "$HOME/unapproved"
[[ ! -e "$HOME/unapproved" ]]
refuse desk ask zh all bad
for mode in classic create gift;do
  for policy in merge rearrange new;do
    dir="$HOME/$mode-$policy"
    wall=mountain
    [[ "$mode" == create ]] && wall=keep
    [[ "$mode" == gift ]] && wall=image
    echo "{\"scope\":\"all\",\"mode\":\"$mode\",\"wallpaper\":\"$wall\",\"workspace\":\"$policy\"}" >"$HOME/input"
    if [[ "$wall" == image ]];then
      desk fresh "$HOME/input" "$dir" Resources/album1.jpg >/dev/null
      cmp "$dir/Wallpaper.image" Resources/album1.jpg
      ! grep -q 'album1' "$dir/setup.json" || exit 4
    else
      desk fresh "$HOME/input" "$dir" >/dev/null
    fi
    desk validate "$dir" >/dev/null
    [[ "$(plutil -extract workspace raw "$dir/setup.json")" == "$policy" &&
       "$(plutil -extract organize raw "$dir/setup.json")" == later &&
       "$(plutil -extract folders.0.shortcut raw "$dir/setup.json")" == downloads &&
       "$(plutil -extract words.3 raw "$dir/setup.json")" == 记录 ]]
  done
done
echo 'PASS minimal first-run choices, all workspaces, no remembered details and locally selected image'
ln -s "$PWD/Resources/album1.jpg" "$HOME/link.jpg"
refuse desk fresh "$HOME/input" "$HOME/invalid" "$HOME/link.jpg"
refuse desk fresh "$HOME/input" "$HOME/invalid" "$HOME/input"
refuse desk fresh Example/Classic.json "$HOME/invalid" Resources/album1.jpg
[[ ! -e "$HOME/invalid" ]]
base="$HOME/Library/Application Support/FangDesk/Series6"
id=$(uuidgen)
pr="$base/Profiles/$id"
mkdir -p "$base/Profiles"
cp -R "$HOME/gift-merge" "$pr"
echo "$id" >"$base/Current"
layout='{"basis":[3840,2160],"reserved":[[120,120,680,360]],"omit":["calendar"],"positions":{"hour":[3120,110]}}'
echo "{\"version\":\"$(cat VERSION)\",\"profile\":\"$id\",\"layout\":{\"spec\":$layout}}" >"$pr/status.json"
echo '{"scope":"widgets","mode":"create","wallpaper":"image","tools":["hour","calendar"]}' >"$HOME/input"
desk prepare "$HOME/input" "$HOME/extend" >/dev/null
desk validate "$HOME/extend" >/dev/null
cmp "$pr/Wallpaper.image" "$HOME/extend/Wallpaper.image"
[[ "$(plutil -extract layout.omit.0 raw "$HOME/extend/setup.json")" == calendar ]]
echo "PASS live layout and chosen local image carry across chapters"
function patch_layout { osascript -l JavaScript scripts/plan.js layout-request "$pr/setup.json" "$(uuidgen)" "$id" "$1" }
echo "$layout" > "$HOME/layout"
patch_layout "$HOME/layout" | plutil -extract layout.positions.hour.0 raw -o - - | grep -q '3120'
patch_layout reset | plutil -extract layout json -o - - | grep -q '{}'
patch_layout undo | plutil -extract undo raw -o - - | grep -q true
for spec in '{"omit":["sky"]}' '{"positions":{"hour":[-1,0]},"basis":[1024,768]}' \
 '{"omit":["hour","hour"]}' '{"reserved":[[0,0,200,100]]}' '{"basis":[1920,1080],"positions":{"sky":[400,0]}}' \
 '{"reserved":[[1900,1000,100,100]],"basis":[1920,1080]}' '{"omit":["Other.html"]}' '{"command":"run"}' \
 '{"positions":{"year":[20,20]},"omit":["year"],"basis":[1024,768]}' '{"basis":null}' '{"omit":null}';do
  echo "$spec" >"$HOME/invalid"
  refuse patch_layout "$HOME/invalid"
done
refuse desk layout "$HOME/layout"
for pair in '"workspace":"delete"' '"layout":{"shell":"rm"}' '"organize":"review","folders":[{"name":"A","shortcut":"downloads"},{"name":"B"},{"name":"C"},{"name":"D"}]' \
 '"folders":[{"name":"A","shortcut":"../"},{"name":"B"},{"name":"C"},{"name":"D"}]' \
 '"folders":[{"name":"A","shortcut":"music"},{"name":"B","shortcut":"music"},{"name":"C"},{"name":"D"}]';do
  echo "{\"mode\":\"classic\",\"wallpaper\":\"mountain\",$pair}" >"$HOME/err"
  refuse desk fresh "$HOME/err" "$HOME/rejected"
done
echo 'PASS unknown operations, unsafe folders, dead sessions, duplicate cards, malformed coordinates and stale wallpaper inputs refused'
