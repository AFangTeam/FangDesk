#!/bin/zsh -f
# Only local templates and isolated profiles. No real desktop, dialogs or network.
emulate -LR zsh
set -eu
setopt pipefail
cd "${0:A:h:h}"
umask 077
mkdir -p .build
export HOME=$(mktemp -d "$PWD/.build/recipes.XXXXXXXX")
export CFFIXED_USER_HOME="$HOME"
function draft_card { /bin/zsh -f scripts/setup.zsh "$@"; }
draft_card fresh Example/PaperPlane.json "$HOME/plane" > "$HOME/receipt"
draft_card validate "$HOME/plane" >/dev/null
grep -q '留几分钟给自己' "$HOME/plane/Widgets/Letter.html"
if grep -q '留几分钟给自己' "$HOME/receipt" "$HOME/plane/setup.json";then exit 2;fi
cat > "$HOME/choices.json" <<'JSON'
{"mode":"create","wallpaper":"keep","scope":"widgets","cards":[
 {"template":"Letter","data":{"title":"私密标题","lines":["<b>$&","</script>","今天好吗"]}},
 {"template":"NextTrain","data":{"name":"去海边","days":[1,2,3,4,5],"departures":["07:00","07:11","07:25"],"lead":16}},
 {"template":"Pack","data":{"title":"去上课","items":["笔","纸","水杯","门卡"]}},
 {"template":"CallHome","data":{"minutes":15,"cities":[{"name":"家","zone":"Asia/Shanghai","start":720,"end":840},{"name":"宿舍","zone":"Europe/London","start":480,"end":810}]}}
]}
JSON
draft_card fresh "$HOME/choices.json" "$HOME/mix" > "$HOME/receipt"
draft_card validate "$HOME/mix" >/dev/null
grep -Fq '\u003c/script\u003e' "$HOME/mix/Widgets/Letter.html"
grep -Fq '\u003cb\u003e$\u0026' "$HOME/mix/Widgets/Letter.html"
grep -q '去海边' "$HOME/mix/Widgets/NextTrain.html"
grep -q '宿舍' "$HOME/mix/Widgets/CallHome.html"
grep -q '门卡' "$HOME/mix/Widgets/Pack.html"
if grep -Eq '私密标题|今天好吗|去海边|宿舍|门卡' "$HOME/receipt" "$HOME/mix/setup.json"; then exit 2;fi
echo 'PASS four pinned templates, private inputs, closed tags and literal replacement tokens'
function invalid_input {
  local file="$1" edit="$2"
  sed "$edit" "$file" > "$HOME/bad"
  if draft_card fresh "$HOME/bad" "$HOME/invalid" >"$HOME/error.log" 2>&1 || [[ -e "$HOME/invalid" ]];then
    print -ru2 -- "Rejected recipe wrote a draft: $edit";exit 2
  fi
}
for edit in 's/07:11/07:00/' 's/07:00/27:61/' 's/"lead":16/"lead":0/' 's/门卡/笔/' \
  's/NextTrain/Unknown/' 's/Asia\/Shanghai/Never\/Example/' 's/Pack/..\/Pack/' 's/"template":"Letter"/"template":"Letter","project":{}/'; do
  invalid_input "$HOME/choices.json" "$edit"
done
for edit in 's/34,43/102,0/' 's/34,43/"x",1/' 's/34,43/4/' 's/34,43/true,1/';do
  invalid_input Example/PaperPlane.json "$edit"
done
mkdir -p "$HOME/theme"
echo '{"version":1,"widgets":{},"motif":"ink","skyLines":[[[0,10],[52,59],[95,10],[0,10]]]}' > "$HOME/theme/Theme.json"
draft_card validate-style "$HOME/theme" >/dev/null
echo '{"version":1,"widgets":{},"motif":"trace","skyLines":[[[1,2],[1,2]]]}' > "$HOME/theme/Theme.json"
if draft_card validate-style "$HOME/theme" > "$HOME/invalid-style.log" 2>&1;then exit 2;fi
echo 'PASS invalid schedules, paths, card data and non-numeric traces rejected before installation'
