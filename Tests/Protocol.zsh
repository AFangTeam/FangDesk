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
base="$HOME/Library/Application Support/FangDesk/Series7"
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
mkdir -p "$HOME/Desktop/毕业设计" "$HOME/Desktop/旧照片" "$HOME/Desktop/安装.app"
[[ "$(setup survey --counts-only)" == '{"media":1,"projects":1,"images":1,"other":1,"folders":2}' ]]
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
[[ "$(plutil -extract organize raw "$HOME/three/setup.json")" == review ]]
seed_profile "$HOME/three"
setup prepare "$HOME/three.json" "$HOME/repeated"
cmp "$HOME/three/setup.json" "$HOME/repeated/setup.json"
[[ ! -e "$HOME/two/ReviewFolders" && ! -e "$HOME/repeated/ReviewFolders" ]]
setup prepare "$HOME/one.json" "$HOME/sortAgain"
[[ -f "$HOME/sortAgain/ReviewFolders" ]]
echo 'PASS explicit repeat sorting gets a new review, independent widget edits do not'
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
new="$HOME/style"
mkdir "$new"
cp Example/Theme.json "$new/"
setup validate-style "$new"
mkdir "$new/Backgrounds"
cp Resources/album2.jpg "$new/Backgrounds/Sea.jpg"
reject setup validate-style "$new"
echo '{"version":1,"widgets":{"hour":{"images":["Sea.jpg"],"pattern":"stars","opacity":0.5}}}' > "$new/Theme.json"
setup validate-style "$new"
exported="$HOME/empty"
setup export-style "$exported"
setup validate-style "$exported"
reject setup export-style "$exported"
pr="$base/Profiles/$cur"
mkdir "$HOME/marks"
for mark in auto sun moon constellation arc ripple glint flight planet sprig sail aurora meteor fireflies mistbow tide petals trace ink lantern kite drawing fireworks;do
  echo "{\"version\":1,\"widgets\":{},\"motif\":\"$mark\"}" > "$HOME/marks/Theme.json"
  case "$mark" in
    lantern|kite|drawing|fireworks) reject setup validate-style "$HOME/marks";;
    *) setup validate-style "$HOME/marks";;
  esac
done
for mark in lantern kite; do
  sed -e "s/\"motif\":\"moon\"/\"motif\":\"$mark\",\"wallpaper\":\"keep\",\"placement\":[0.63,0.39]/" "$HOME/three.json" > "$HOME/old"
  setup fresh "$HOME/old" "$HOME/mark-$mark"
  (( $(plutil -extract placement.0 raw "$HOME/mark-$mark/setup.json") == 0.5 ))
  [[ "$(plutil -extract motif raw "$HOME/mark-$mark/setup.json")" == auto ]]
done
live='{"theme":"base","clockCentered":true,"elementVisible":true,"onSelectedDesktop":true,"status":"preview","skyChoices":["arc","glint"]}'
function choose_sky { /usr/bin/osascript -l JavaScript scripts/plan.js sky-choice "$1" "$2" }
[[ $(choose_sky "$live" arc) == base && $(choose_sky "$live" auto) == base ]]
reject choose_sky "$live" moon
reject choose_sky "$live" lantern
reject choose_sky "${live/true/false}" glint
reject setup sky arc
/usr/bin/osascript -l JavaScript scripts/plan.js sky-theme "" auto > "$HOME/marks/Theme.json"
setup validate-style "$HOME/marks"
/usr/bin/osascript -l JavaScript scripts/plan.js sky-theme "$new/Theme.json" glint > "$HOME/pick.json"
[[ "$(plutil -extract widgets.hour.images.0 raw "$HOME/pick.json")" == Sea.jpg ]]
[[ "$(plutil -extract motif raw "$HOME/pick.json")" == glint ]]
echo 'PASS eighteen approved marks, auto and old setup normalization'
token=$(setup reload)
[[ "$token" == *"$(<"$pr/ReloadCards")"* ]]
last=$(<"$pr/ReloadCards")
setup reload >/dev/null
[[ "$last" != "$(<"$pr/ReloadCards")" ]]
echo 'PASS HTML refresh uses an isolated, verifiable request'
mkdir -p "$pr/Looks"
id=$(uuidgen)
cp -R "$new" "$pr/Looks/$id"
echo "{\"current\":\"$id\"}" > "$pr/Look.json"
setup export-style "$HOME/export"
diff -qr "$new" "$HOME/export"
setup prepare "$HOME/three.json" "$HOME/with-style"
cmp "$new/Theme.json" "$HOME/with-style/Theme.json"
cmp "$new/Backgrounds/Sea.jpg" "$HOME/with-style/Backgrounds/Sea.jpg"
echo 'PASS native visual draft, exported revision and chapter inheritance'
for bad in '"images":["../Sea.jpg"]' '"images":["https://a"]' '"pattern":"x"' '"size":"4x4"' '"opacity":-1' '"crop":[0,2]' '"paper":["red"]' '"symbol":"../"' '"ink":"#abc"' '"cmd":"echo"' '"images":null';do
  echo "{\"version\":1,\"widgets\":{\"hour\":{$bad}}}" > "$exported/Theme.json"
  reject setup validate-style "$exported"
done
ln -s "$new/Backgrounds" "$exported/Backgrounds"
cp "$new/Theme.json" "$exported/Theme.json"
reject setup validate-style "$exported"
echo 'junk' > "$new/Backgrounds/Sea.jpg"
reject setup validate-style "$new"
echo 'PASS rejects unreferenced, remote, damaged, linked and out-of-bounds styles'
echo '{"scope":"all","mode":"create","wallpaper":"keep","organize":"later","goals":[{"title":"写","count":0,"target":1},{"title":"读","count":0,"target":1},{"title":"跑","count":0,"target":1}],"action":"focus","tools":["hour","year"],"words":["写作","晨跑","学习","自由"]}' > "$HOME/skin-only"
setup fresh "$HOME/skin-only" "$HOME/no-code"
cp Example/Theme.json "$HOME/no-code"
setup validate "$HOME/no-code"
[[ $(plutil -extract rehearse raw "$HOME/no-code/setup.json") == true ]]
for bad in '[]' '["再见","再见","阅读","日出"]';do
  sed -E "s/\"words\":\\[[^]]*\\]/\"words\":$bad/" "$HOME/skin-only" > "$HOME/missing"
  reject setup fresh "$HOME/missing" "$HOME/no-keywords"
done
echo 'PASS native-only mode keeps rehearsal and requires four distinct finale words'
for tone in auto coast sunrise night;do
  sed "s/^{/{\"tone\":\"$tone\",/" "$HOME/skin-only" > "$HOME/palette"
  setup fresh "$HOME/palette" "$HOME/tone-$tone"
  setup validate "$HOME/tone-$tone"
  if [[ "$tone" == auto ]];then
    [[ ! -f "$HOME/tone-$tone/Theme.json" ]]
  else
    setup validate-style "$HOME/tone-$tone"
    [[ $(plutil -extract widgets.calendar.pattern raw "$HOME/tone-$tone/Theme.json") == orbit ]]
    [[ $(plutil -extract widgets.habit.pattern raw "$HOME/tone-$tone/Theme.json") == plain ]]
  fi
done
echo 'PASS one choice produces an editable native palette or keeps wallpaper colors'
for series in 0.2 0.3 0.4 0.5 0.6;do
  old="${base:h}"
  if [[ $series == 0.3 ]];then old="$old/Series3";fi
  if [[ $series == 0.4 ]];then old="$old/Series4";fi
  if [[ $series == 0.5 ]];then old="$old/Series5";fi
  if [[ $series == 0.6 ]];then old="$old/Series6";fi
  newid=$(uuidgen)
  mkdir -p "$old/Profiles/$newid"
  echo "$newid" > "$old/Current"
  record="$old/Profiles/$newid/goals.json"
  /usr/bin/osascript -l JavaScript -e 'JSON.stringify({goals:[{title:"写诗",count:3,target:7},{title:"散步",count:18,target:25},{title:"绘画",count:0,target:1}],words:["春","夏","秋","冬"],focus:2,weeks:Array(52).fill(0)})' > "$record"
  cp "$record" "$HOME/old.goals"
  tmp="$HOME/keep-$series"
  setup fresh Example/Tailored.json "$tmp"
  setup retain-goals "$series" "$tmp"
  cmp "$record" "$HOME/old.goals"
  [[ "$(plutil -extract goals.1.count raw "$tmp/KeptGoals.json")" == 18 &&
     "$(plutil -extract words.0 raw "$tmp/KeptGoals.json")" == 晨跑 ]]
  reject setup retain-goals "$series" "$tmp"
done
echo 'PASS optional older wishes carry counts, use new words and preserve all five original versions'
