#!/bin/zsh
# Maintainer build only. The viewer path has no compiler or Python dependency.
emulate -LR zsh
set -eu
setopt pipefail
cd "${0:A:h}"
if [[ -z "${DEVELOPER_DIR:-}" && -d /Applications/Xcode.app/Contents/Developer ]]; then
 export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
version=$(<VERSION)
revision=${FD_REVISION:-$(git rev-parse --verify HEAD 2>/dev/null || echo local)}
[[ $revision =~ '^(local|[0-9a-f]{40})$' && $version =~ '^[0-9]+\.[0-9]+\.[0-9]+$' ]] || exit 2
mkdir -p .build/cache
stage=$(mktemp -d "$PWD/.build/build.XXXXXXXX")
app="$stage/FangDesk.app"
mkdir -p "$app/Contents/"{MacOS,Resources}
if [[ ${1:-release} == test ]]; then cp -X Resources/album[0-4].jpg "$app/Contents/Resources/"; fi
cp -X LICENSE NOTICE.md "$app/Contents/Resources/"
cp -X Resources/{Mountain.icns,simon-berger-twukN12EN7c-unsplash.jpg} "$app/Contents/Resources/"
cp -RX Resources/{zh-Hans,zh-Hant-TW}.lproj "$app/Contents/Resources/"
sed -e "s/>VERSION</>$version</" -e "s/>REVISION</>$revision</" Info.plist > "$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist"
flags=(-swift-version 5 -j 5 -module-cache-path "$PWD/.build/cache" -file-prefix-map "$PWD=FangDesk" -debug-prefix-map "$PWD=FangDesk")
files=(Sources/*.swift)
archs=(arm64 x86_64)
case ${1:-release} in
 test) flags+=(-D FD_TEST); files+=(Tests/*.swift); archs=($(uname -m));;
 quick) archs=($(uname -m));;
 release) flags+=(-O);;
 *) exit 2;;
esac
for cpu in $archs; do
 mkdir -p "$stage/$cpu"
 xcrun swiftc "${flags[@]}" -target "$cpu-apple-macosx14.0" -module-name FangDesk "$files[@]" -o "$stage/$cpu/FangDesk"
done
xcrun lipo -create "$stage"/*/FangDesk -output "$app/Contents/MacOS/FangDesk"
codesign --force --options runtime --entitlements FangDesk.entitlements --sign - "$app"
codesign --verify --strict "$app"
echo "$app"
