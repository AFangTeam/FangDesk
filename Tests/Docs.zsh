#!/bin/zsh -f
# Keep spoken prompts, release pins and the short setup protocol synchronized.
emulate -LR zsh
set -eu
setopt pipefail
cd "${0:A:h:h}"
prompts=("${(@f)$(awk '/^```text$/{getline;print}' docs/PROMPTS.zh-CN.md)}")
[[ $#prompts == 4 ]]
for phrase in "$prompts[@]"; do
  [[ "$phrase" == *'GitHub 上的 AFangTeam/FangDesk2027，'* && "$phrase" != *".com"* && "$phrase" != *"http"* ]]
  [[ "${phrase/AFangTeam\/FangDesk2027/}" != *"/"* ]]
  [[ $(grep -Fx -c -- "$phrase" README.zh-CN.md) == 1 ]]
done
for page in README.md README.zh-CN.md;do
  [[ $(grep -c '^```text$' "$page") == 4 ]]
  awk '/^```text$/{getline;if(gsub(/AFangTeam\/FangDesk2027/,"")!=1 || $0 ~ /http|[.]com|\//)exit 1}' "$page"
done
guide=docs/AGENT_START.md
[[ "$prompts[4]" == "用 GitHub 上的 AFangTeam/FangDesk2027，帮我配好阿方同款 Mac 桌面。" ]]
grep -Fqx "> $prompts[4]" "$guide"
for request in '用 GitHub 上的 AFangTeam/FangDesk2027，帮我配一套适合我的 Mac 桌面。' '参考 GitHub 上的 AFangTeam/FangDesk2027，凭你对我的了解，做些真正能帮到我、让我惊喜的小组件。';do
  for page in docs/PROMPTS.zh-CN.md README.zh-CN.md "$guide";do
    grep -Fqx "> $request" "$page"
  done
done
for page in AGENTS.md README.zh-CN.md docs/PROMPTS.zh-CN.md "$guide" scripts/choose.js;do
  grep -Fq '让 Agent 自由创作，给我惊喜' "$page"
done
grep -Fqx 'MIT License' LICENSE
grep -Fq 'Copyright (c) 2026 AFangTeam' LICENSE
for page in README.md README.zh-CN.md NOTICE.md;do
  grep -Fq '(LICENSE)' "$page"
  if grep -Ei '供评估使用|暂未选定|available for evaluation|no separate open-source' "$page";then exit 1;fi
done
for page in README.md README.zh-CN.md;do
  grep -Fq '(docs/FREE.md)' "$page"
  for image in docs/call-home{,-next}.png;do
    [[ -s "$image" ]] && grep -Fq "$image" "$page" || exit 1
  done
done
echo 'PASS distinct prompts for choosing a route and free creation, example previews and MIT notices'
grep -Eq '^src=https://raw\.githubusercontent\.com/AFangTeam/FangDesk2027/[0-9a-f]{40}$' "$guide"
grep -Fqx 'readonly project=FangDesk2027' scripts/setup.zsh
grep -Fqx 'readonly repository="https://github.com/$owner/$project"' scripts/setup.zsh
grep -Fq 'https://api.github.com/repos/$owner/$project/releases/tags/' scripts/setup.zsh
grep -Fq 'withTitle:"FangDesk2027"' scripts/choose.js
grep -Fq 'AFangTeam/FangDesk2027' Sources/Profile.swift
for page in README.md README.zh-CN.md AGENTS.md; do
  grep -Fqx '# FangDesk2027' "$page"
done
digests=$(grep -E '^[0-9a-f]{64}  scripts/' "$guide")
[[ "$digests" == "$(shasum -a 256 scripts/{setup.zsh,plan.js,choose.js})" ]]
for doc in README.md README.zh-CN.md; do
  for name in fangdesk native focus finale elements blend writer photographer utilities marks; do
    [[ -s "docs/$name.jpg" ]] && grep -Fq "(docs/$name.jpg)" "$doc" || exit 1
  done
  [[ -s docs/reflow.png ]] && grep -Fq "(docs/reflow.png)" "$doc" || exit 1
  for file in immersive.jpg paper-plane.jpg postcard.png postcard-open.png next-train.png pack.png CARDS.md;do
    [[ -s "docs/$file" ]] && grep -Fq "docs/$file" "$doc" || exit 1
  done
  grep -Fq "(docs/TOOLKIT.md)" "$doc"
  grep -Fq "(docs/LAYOUT.md)" "$doc"
  grep -Fq "(docs/SKY.md)" "$doc"
  grep -Fq "(docs/THEMES.md)" "$doc"
  grep -Fq "<details>" "$doc"
  grep -Fq "(docs/AGENT_START.md)" "$doc"
done
for name in Letter NextTrain Pack CallHome;do
  digest=$(shasum -a 256 "Example/$name.html" | awk '{print $1}')
  grep -Fq "$name) digest=$digest;;" scripts/setup.zsh
done
grep -Fq "v$(cat VERSION)" "$guide"
grep -Fq 'artwork.mode' "$guide"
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
