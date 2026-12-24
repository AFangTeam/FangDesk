#!/bin/zsh -f
# Keep spoken prompts, release pins and the short setup protocol synchronized.
emulate -LR zsh
set -eu
setopt pipefail
cd "${0:A:h:h}"
prompts=("${(@f)$(awk '/^```text$/{getline;print}' docs/PROMPTS.zh-CN.md)}")
[[ $#prompts == 4 ]]
for phrase in "$prompts[@]"; do
  [[ "$phrase" == *'GitHub 上 AFangTeam 的 FangDesk'* && "$phrase" != *"/"* && "$phrase" != *".com"* && "$phrase" != *"http"* ]]
  [[ $(grep -Fx -c -- "$phrase" README.zh-CN.md) == 1 ]]
done
for page in README.md README.zh-CN.md;do
  [[ $(grep -c '^```text$' "$page") == 4 ]]
  awk '/^```text$/{getline;if($0 ~ /http|[.]com|\// || $0 !~ /AFangTeam/ || $0 !~ /FangDesk/)exit 1}' "$page"
done
guide=docs/AGENT_START.md
grep -Fqx "src=https://raw.githubusercontent.com/AFangTeam/FangDesk/v$(cat VERSION)" "$guide"
digests=$(grep -E '^[0-9a-f]{64}  scripts/' "$guide")
[[ "$digests" == "$(shasum -a 256 scripts/{setup.zsh,plan.js,choose.js})" ]]
for doc in README.md README.zh-CN.md; do
  for name in fangdesk native focus finale elements blend writer photographer utilities marks; do
    [[ -s "docs/$name.jpg" ]] && grep -Fq "(docs/$name.jpg)" "$doc" || exit 1
  done
  [[ -s docs/reflow.png ]] && grep -Fq "(docs/reflow.png)" "$doc" || exit 1
  grep -Fq "(docs/TOOLKIT.md)" "$doc"
  grep -Fq "(docs/LAYOUT.md)" "$doc"
  grep -Fq "(docs/SKY.md)" "$doc"
  grep -Fq "(docs/THEMES.md)" "$doc"
  grep -Fq "<details>" "$doc"
  grep -Fq "(docs/AGENT_START.md)" "$doc"
done
grep -Fq 'fd layout' "$guide"
grep -Fq 'fd inspect' "$guide"
grep -Fq 'fd sky glint' "$guide"
grep -Fq 'clockCentered=true' "$guide"
grep -Fq 'retain-goals 0.4 draft' "$guide"
grep -Fq 'fd style draft' "$guide"
grep -Fq 'workspace=single-space' "$guide"
grep -Fq 'fd restore' "$guide"
grep -Fq 'desktopReady=true' "$guide"
grep -Fq 'folderShortcuts=0' "$guide"
for token in 'onlyCategories=true' 'remaining=0' 'otherIcons=0' 'remainingFolders=0' 'fd catalog' 'categoryNames' 'groupedFolders' 'albumVisible' 'supplements';do
  grep -Fq "$token" "$guide"
done
for page in README.md README.zh-CN.md "$guide" docs/PROMPTS.zh-CN.md AGENTS.md;do
  if grep -Eq 'four visual shortcuts|four illustrated shortcuts|四个分类入口|原文件留在原位|退出即还原|organize\W+later' "$page";then exit 1;fi
done
echo 'PASS real desktop, review and recovery instructions'
echo 'PASS four standalone address-free prompts and pinned helper digests'
echo 'PASS native theme, desktop guidance and gallery links'
