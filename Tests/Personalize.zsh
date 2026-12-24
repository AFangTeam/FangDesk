#!/bin/zsh -f
emulate -LR zsh
set -eu
setopt pipefail
cd "${0:A:h:h}"
umask 077
mkdir -p .build
export HOME=$(mktemp -d "$PWD/.build/personal.XXXXXXXX")
export CFFIXED_USER_HOME="$HOME"
function design_plan { /bin/zsh -f scripts/setup.zsh "$@"; }
design_plan catalog > "$HOME/catalog.json"
[[ $(plutil -extract folders.min raw "$HOME/catalog.json") == 3 && $(plutil -extract folders.max raw "$HOME/catalog.json") == 5 ]]
[[ $(plutil -extract sizes.water.1 raw "$HOME/catalog.json") == 2x1 && $(plutil -extract links.reflection raw "$HOME/catalog.json") == resume ]]
[[ $(plutil -extract scenes.flight raw "$HOME/catalog.json") == "clear sky" && $(plutil -extract scenes.sail raw "$HOME/catalog.json") == "calm water" ]]
echo 'PASS small agent catalog includes sizes, actions, scenes and groups'

# Exercise the actual handoff without displaying dialogs, reading a real desktop or installing an app.
{
  cat scripts/choose.js
  cat <<'JXA'
function run() {
    const answers=[2,0]
    return JSON.stringify(interview(()=>answers.shift(),false))
}
JXA
} | /usr/bin/osascript -l JavaScript - > "$HOME/chosen.json"
grep -q agentBrief "$HOME/chosen.json"
design_plan fresh "$HOME/chosen.json" "$HOME/host" > "$HOME/host-summary"
grep -q agentNote "$HOME/host-summary"
if grep -qE 'agentBrief|只供参考' "$HOME/host/setup.json" "$HOME/host-summary" ||
   grep -q agentNote "$HOME/host/setup.json";then exit 2;fi
design_plan validate "$HOME/host"
echo '{"mode":"gift","scope":"surprise","wallpaper":"keep"}' > "$HOME/input"
design_plan fresh "$HOME/input" "$HOME/chapter" > "$HOME/chapter-summary"
if grep -q agentNote "$HOME/chapter-summary";then exit 3;fi
for other in classic create;do
  sed "s/\"gift\"/\"$other\"/" "$HOME/chosen.json" > "$HOME/not-gift"
  if design_plan fresh "$HOME/not-gift" "$HOME/wrong-$other" >"$HOME/reject.log" 2>&1;then exit 4;fi
done
echo 'PASS creative handoff is transient and separate from the surprise chapter'
design_plan fresh Example/CallHome.json "$HOME/call" > "$HOME/call-summary"
cp Example/CallHome.html "$HOME/call/Widgets/"
[[ $(design_plan validate "$HOME/call") == 'gift keep 1 widgets' ]]
[[ $(plutil -extract layout.omit.0 raw "$HOME/call/setup.json") == wishes ]]
for field in tools fill;do
  [[ $(plutil -extract "$field" json -o - "$HOME/call/setup.json") == '[]' ]]
done
if grep -qE '"(words|folders|action|motif|agentBrief|agentNote)"' "$HOME/call/setup.json";then exit 5;fi
echo 'PASS one personal card can run without a clock, folder moves, visible goals or filler tools'
for route in Writer Classic Photographer Adaptive;do
  design_plan fresh "Example/$route.json" "$HOME/$route" >/dev/null
  design_plan validate "$HOME/$route"
done
echo '{"scope":"all","mode":"classic","wallpaper":"mountain"}' > "$HOME/input"
design_plan fresh "$HOME/input" "$HOME/auto" >/dev/null
[[ "$(plutil -extract autoFolders raw "$HOME/auto/setup.json")" == true ]]
for route in Writer Classic Photographer;do
  ! grep -q autoFolders "$HOME/$route/setup.json" || exit 5
done
echo '{"scope":"all","mode":"classic","wallpaper":"mountain","categoryNames":{"projects":"开发中","media":"剪辑台","images":"我的镜头"}}' > "$HOME/input"
design_plan fresh "$HOME/input" "$HOME/named" >/dev/null
[[ $(plutil -extract autoFolders raw "$HOME/named/setup.json") == true ]]
design_plan validate "$HOME/named"
echo 'PASS default adaptive sorting, personal vocabulary or explicit author categories'
for act in water rest habit;do
  echo "{\"scope\":\"all\",\"mode\":\"create\",\"wallpaper\":\"keep\",\"tools\":[\"water\",\"habit\",\"rest\",\"milestone\",\"palette\",\"resume\"],\"milestone\":{\"date\":\"2028-02-29\",\"title\":\"出发\"},\"action\":\"$act\",\"fill\":[],\"layout\":{\"omit\":[\"calendar\"]}}" > "$HOME/input"
  design_plan fresh "$HOME/input" "$HOME/$act" >/dev/null
  design_plan validate "$HOME/$act"
done
echo 'PASS six utility tools and shared center actions'
for bad in '"categoryNames":{"unknown":"照片"}' '"categoryNames":{"images":"../private"}' '"categoryNames":{"images":"Docs","media":"docs"}' '"folders":[{"name":"A"},{"name":"B"}]' '"folders":[{"name":"A"},{"name":"B"},{"name":"C"},{"name":"D"},{"name":"E"},{"name":"F"}]' \
  '"folders":[{"name":"A","groups":["images"]},{"name":"B"},{"name":"C","groups":["images"]}]' \
  '"folders":[{"name":"A","groups":["run"]},{"name":"B"},{"name":"C"}]' \
  '"milestone":{"title":"不可能","date":"2027-02-29"}' '"habit":" "' '"fill":["resume","resume"]' \
  '"tools":["water","wrong"]' '"fill":["sky"]' '"autoFolders":1' '"action":"shell"';do
  echo "{\"mode\":\"create\",\"scope\":\"all\",\"wallpaper\":\"keep\",$bad}" > "$HOME/input"
  if design_plan fresh "$HOME/input" "$HOME/invalid-$(uuidgen)" >"$HOME/reject.log" 2>&1;then
    echo "accepted invalid plan $bad"; exit 2
  fi
done
echo 'PASS invalid dynamic counts, duplicate groups, invalid dates, tools, fillers and actions rejected'
