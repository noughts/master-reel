#!/bin/zsh
# master-reel をビルドし、Finder のクイックアクション「MasterReelで超解像」を ~/Library/Services にインストールする。
# 既にインストールされていれば置き換える。

set -euo pipefail

cd "${0:A:h}/.."
swift build -c release

destination="$HOME/Library/Services/Master Reel.workflow"
rm -rf "$destination"
cp -R "QuickAction/Master Reel.workflow" "$destination"
cp .build/release/master-reel "$destination/Contents/Resources/"
print "インストールしました: $destination"
/System/Library/CoreServices/pbs -update
