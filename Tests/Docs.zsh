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
echo 'PASS four standalone address-free prompts and pinned helper digests'
