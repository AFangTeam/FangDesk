#!/bin/zsh -f
# Offline checks of chapter composition with a temporary home and synthetic data.
emulate -LR zsh
set -eu
setopt pipefail
umask 077
cd "${0:A:h:h}"
mkdir -p .build
export HOME=$(mktemp -d "$PWD/.build/flow.XXXXXXXX")
export CFFIXED_USER_HOME="$HOME"
base="$HOME/Library/Application Support/FangDesk/Series3"
function setup { /bin/zsh -f scripts/setup.zsh "$@" }
function seed_profile {
  local id=$(uuidgen)
  mkdir -p "$base/Profiles"
  cp -R "$1" "$base/Profiles/$id"
  echo "$id" > "$base/Current"
}
function reject {
  if "$@" >"$HOME/reject.log" 2>&1;then echo "Unexpected success";exit 3;fi
}
for route in Classic Creative Surprise;do
  for wall in keep mountain;do
    out="$HOME/$route-$wall"
    sed -E "s/\"wallpaper\":\"[a-z]+\"/\"wallpaper\":\"$wall\"/" "Example/$route.json" > "$HOME/answers"
    setup fresh "$HOME/answers" "$out"
    for f in Reading Rest;do
      if grep -q "$f.html" "$out/setup.json";then cp "Example/$f.html" "$out/Widgets/";fi
    done
    setup validate "$out"
    [[ "$(plutil -extract wallpaper raw "$out/setup.json")" == "$wall" ]]
  done
done
echo 'PASS three creative budgets work on both wallpapers'
mkdir "$HOME/Desktop"
touch "$HOME/Desktop"/{"a.mov","a.png","a.md","a.stl","dont.part",".secret.md"}
ln -s "$HOME/Desktop/a.md" "$HOME/Desktop/other.md"
[[ "$(setup survey --counts-only)" == '{"media":1,"projects":1,"images":1,"other":1}' ]]
reject setup survey
reject setup scene
echo '{"scope":"folders","wallpaper":"mountain","mode":"classic","organize":"review"}' > "$HOME/one.json"
echo '{"scope":"widgets","mode":"create","tools":[],"cards":[{"file":"Reading.html","size":"2x1"}],"goals":[{"title":"阅读","count":0,"target":30},{"title":"散步","count":0,"target":10},{"title":"看海","count":0,"target":1}]}' > "$HOME/two.json"
echo '{"scope":"surprise","mode":"gift","motif":"moon","action":"progress","rehearse":false,"words":["月亮","潮汐","走远","回家"],"message":"走到自己喜欢的海边。"}' > "$HOME/three.json"
setup prepare "$HOME/one.json" "$HOME/one"
setup validate "$HOME/one"
seed_profile "$HOME/one"
setup prepare "$HOME/two.json" "$HOME/two"
cp Example/Reading.html "$HOME/two/Widgets"
setup validate "$HOME/two"
seed_profile "$HOME/two"
setup prepare "$HOME/three.json" "$HOME/three"
setup validate "$HOME/three"
cmp "$HOME/two/Widgets/Reading.html" "$HOME/three/Widgets/Reading.html"
[[ "$(plutil -extract chapters.2 raw "$HOME/three/setup.json")" == surprise ]]
[[ "$(plutil -extract wallpaper raw "$HOME/three/setup.json")" == mountain ]]
[[ "$(plutil -extract organize raw "$HOME/three/setup.json")" == later ]]
seed_profile "$HOME/three"
setup prepare "$HOME/three.json" "$HOME/repeated"
cmp "$HOME/three/setup.json" "$HOME/repeated/setup.json"
[[ "$(plutil -extract mode raw "$HOME/two/setup.json")" == create && "$(plutil -extract mode raw "$HOME/three/setup.json")" == gift ]]
reject setup prepare Example/Classic.json "$HOME/unsafe-reset"
echo 'PASS three chapters compose, no re-scan, silent reset or duplication'
cur=$(<"$base/Current")
echo "{\"profile\":\"$cur\",\"version\":\"$(<VERSION)\",\"status\":\"stopped\",\"wallpaper\":\"keep\"}" > "$base/Profiles/$cur/status.json"
setup summary | grep -q '"wallpaper":"keep"'
setup prepare "$HOME/three.json" "$HOME/live"
[[ "$(plutil -extract wallpaper raw "$HOME/live/setup.json")" == keep ]]
echo 'PASS subsequent chapter honors a wallpaper changed in the menu'
for sample in two three;do
  sed 's/^{/{"wallpaper":"keep",/' "$HOME/$sample.json" > "$HOME/solo.json"
  setup fresh "$HOME/solo.json" "$HOME/solo-$sample"
  if [[ $sample == two ]];then cp Example/Reading.html "$HOME/solo-two/Widgets";fi
  setup validate "$HOME/solo-$sample"
done
echo 'PASS independent tools and surprise entries'
mkdir "$HOME/bad" "$HOME/bad/Widgets"
cp Example/Reading.html "$HOME/bad/Widgets"
for expr in 's/2x1/3x1/' 's/Reading.html/Other.html/' 's/"review"/"unknown"/;s/"later"/"unknown"/' 's@影音创作@../x@';do
  sed "$expr" "$HOME/three/setup.json" > "$HOME/bad/setup.json"
  reject setup validate "$HOME/bad"
done
echo '{"scope":"widgets","cards":[{"file":"Reading.html","size":"2x1","project":{"id":"x","action":"run","label":"Go","shell":"bad"}}],"mode":"create"}' > "$HOME/fail.json"
reject setup prepare "$HOME/fail.json" "$HOME/no"
echo 'PASS unsupported sizes, invalid names, mismatched files and executable fields rejected'
/usr/bin/osascript -l JavaScript Example/WritingProject.js prepare
port="$base/Ports/writing-demo"
ticket=$(uuidgen)
echo "{\"id\":\"$ticket\",\"version\":1,\"action\":\"finish-step\",\"expires\":$(($(date +%s)+30))}" > "$port/Requests/$ticket.json"
for attempt in 1 2;do /usr/bin/osascript -l JavaScript Example/WritingProject.js consume;done
[[ "$(plutil -extract value.count raw "$port/state.json")" == 1 && "$(plutil -extract lastRequest raw "$port/state.json")" == "$ticket" ]]
[[ "$(plutil -extract ok raw "$port/Replies/$ticket.json")" == true ]]
echo 'PASS example project consumes a ticket only once'
