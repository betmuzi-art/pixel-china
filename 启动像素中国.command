#!/bin/zsh
# Resolve paths from the launcher, even when double-clicked in Finder.
set -eu
cd "${0:A:h}"
engine="/Applications/Godot 4.8.app/Contents/MacOS/Godot"
if [[ ! -x "$engine" ]]; then
  engine="$(command -v godot || true)"
  if [[ -z "$engine" || "$("$engine" --version)" != 4.8.* ]]; then
    echo "请用 Godot 4.8 导入本文件夹内的 project.godot，再按 F5。"
    exit 1
  fi
fi
# Refresh cached scenes after a change of engine, import settings or models.
if [[ ! -f .godot/uid_cache.bin || ! -d .godot/imported || project.godot -nt .godot/uid_cache.bin ]] ||
   [[ -n "$(find assets \( -name '*.glb' -o -name '*.glb.import' \) -newer .godot/uid_cache.bin -print -quit)" ]] ||
   [[ -z "$(find .godot/imported -name 'mixc.glb-*.scn' -print -quit)" ]]; then
  "$engine" --headless --path "$PWD" --import
fi
exec "$engine" --path "$PWD" "$@"
