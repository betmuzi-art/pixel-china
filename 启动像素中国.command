#!/bin/zsh
# Resolve paths from the launcher, even when double-clicked in Finder.
set -eu
cd "${0:A:h}"
engine="/Applications/Godot 4.5.app/Contents/MacOS/Godot"
if [[ ! -x "$engine" ]]; then
  engine="$(command -v godot || true)"
fi
if [[ -z "$engine" ]]; then
  echo "请用 Godot 4.5 导入本文件夹内的 project.godot，再按 F5。"
  exit 1
fi
# Import newly checked-out or rebuilt city assets before the first game run.
if [[ ! -f .godot/uid_cache.bin || ! -d .godot/imported ]] || [[ -n "$(find assets -name '*.glb' -newer .godot/uid_cache.bin -print -quit 2>/dev/null)" ]] || [[ -z "$(find .godot/imported -name 'mixc.glb-*.scn' -print -quit 2>/dev/null)" ]]; then
  "$engine" --headless --path "$PWD" --import
fi
exec "$engine" --path "$PWD" "$@"
