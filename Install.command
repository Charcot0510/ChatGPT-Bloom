#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ ! -d /Applications/ChatGPT.app && ! -d "$HOME/Applications/ChatGPT.app" ]]; then
  echo '请先将 ChatGPT.app 安装到应用程序目录。'
  exit 1
fi
dest="$HOME/Applications/ChatGPT Bloom.app"
if [[ -e "$dest" ]] && [[ "$(plutil -extract CFBundleIdentifier raw "$dest/Contents/Info.plist")" != io.github.charcot0510.chatgpt-bloom ]]; then
  echo '已有其他同名应用，未覆盖。'
  exit 1
fi
bash build.sh
mkdir -p "$HOME/Applications"
ditto "build/ChatGPT Bloom.app" "$dest"
codesign --verify --strict "$dest"
echo "安装完成。请将 $dest 拖入 Dock。"
