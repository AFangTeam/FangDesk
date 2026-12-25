#!/bin/zsh -f
# Maintainer-only. Uses a logged-in Mac, builds test code and briefly shows desktop panels.
emulate -LR zsh
set -eu
setopt pipefail
cd "${0:A:h:h}"
umask 077
mkdir -p .build
dest=$(mktemp -d "$PWD/.build/test.XXXXXXXX")
echo "Results: $dest"
zsh -n scripts/setup.zsh
zsh -f Tests/Docs.zsh
zsh -f Tests/Protocol.zsh
zsh -f Tests/Personalize.zsh
zsh -f Tests/Recipes.zsh
zsh -f Tests/Placement.zsh
cat scripts/choose.js Tests/Choices.js | osascript -l JavaScript -
cat scripts/plan.js Tests/Scene.js | osascript -l JavaScript - "$PWD"/Resources/*.jpg
[[ "$(cat VERSION)" = "$(sed -n 's/^readonly version=//p' scripts/setup.zsh)" ]]
for wall in mountain keep; do
  for mode in classic create gift; do
    draft="$dest/$mode-$wall"
    mkdir -p "$draft/Widgets"
    if [[ "$mode" = gift ]]; then
      sed "s/\"wallpaper\": \"keep\"/\"wallpaper\": \"$wall\"/" Example/gift.json > "$draft/setup.json"
    else
      echo "{\"version\":1,\"mode\":\"$mode\",\"wallpaper\":\"$wall\"}" > "$draft/setup.json"
    fi
    if [[ "$mode" = create ]]; then
      if zsh -f scripts/setup.zsh validate "$draft" >"$dest/rejected.log" 2>&1;then exit 1;fi
      cp Example/Reading.html "$draft/Widgets/"
    fi
    zsh -f scripts/setup.zsh validate "$draft"
  done
done
function reject_draft {
  local bad="$dest/bad"
  mkdir -p "$bad/Widgets"
  print -r -- "$1" > "$bad/setup.json"
  if zsh -f scripts/setup.zsh validate "$bad" >>"$dest/rejected.log" 2>&1;then
    echo 'An invalid draft passed validation'; exit 1
  fi
}
reject_draft '{"version":1,"mode":"gift","wallpaper":"keep"}'
reject_draft '{"version":1,"mode":"classic","wallpaper":"keep","placement":[0.01,0.99]}'
reject_draft '{"version":1,"mode":"classic","wallpaper":"keep","motif":"drawing","drawing":[[[1,1],[198,1]]]}'
reject_draft '{"version":1,"mode":"classic","wallpaper":"keep","extension":true}'
ln -s "$PWD/Example/Reading.html" "$dest/bad/Widgets/Test.html"
reject_draft '{"version":1,"mode":"create","wallpaper":"mountain"}'
echo 'PASS six plans and rejection cases'
./build.sh test > "$dest/build.log"
app=$(tail -1 "$dest/build.log")
codesign -d --entitlements :- "$app" > "$dest/rights.plist" 2>/dev/null
plutil -convert xml1 -o - "$dest/rights.plist" | grep -F -A1 '<key>com.apple.security.personal-information.calendars</key>' | grep -q '<true/>'
[[ -n "$(plutil -extract NSCalendarsFullAccessUsageDescription raw "$app/Contents/Info.plist")" ]]
echo 'PASS bundled calendar entitlement and full-access description'
# The test process itself has no developer tool search path. This does not emulate a clean Mac.
mkdir "$dest/TestHome"
for locale in zh-TW zh-CN en-US; do
  expected=zh-Hans
  if [[ $locale == zh-TW ]]; then expected=zh-Hant-TW; fi
  /usr/bin/env -i HOME="$dest/TestHome" CFFIXED_USER_HOME="$dest/TestHome" PATH=/nonexistent \
    "$app/Contents/MacOS/FangDesk" --locale-check "$expected" -AppleLanguages "($locale)"
done
HOME="$dest/TestHome" CFFIXED_USER_HOME="$dest/TestHome" \
  /bin/zsh -f scripts/setup.zsh fresh Example/PaperPlane.json "$dest/Plane" >/dev/null
/usr/bin/env -i HOME="$dest/TestHome" CFFIXED_USER_HOME="$dest/TestHome" TMPDIR="${TMPDIR:-/tmp}" PATH=/nonexistent DEVELOPER_DIR=/absent SDKROOT=/absent \
  "$app/Contents/MacOS/FangDesk" --check "$dest" "$PWD/Example/Reading.html" 每天读十页书 -AppleLanguages "(zh-CN)" 2>&1 | tee "$dest/results.log"
echo "Application checks passed: $(grep -c '^PASS ' "$dest/results.log")"
