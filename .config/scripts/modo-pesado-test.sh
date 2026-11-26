#!/bin/bash
set -euo pipefail
export MODO_PESADO_SOURCE_ONLY=1
source "$HOME/.local/bin/modo-pesado"

fail=0
check() {
  local name=$1 expect=$2
  shift 2
  if is_protected_line "$@"; then got=0; else got=1; fi
  if (( got == expect )); then
    printf 'ok %s\n' "$name"
  else
    printf 'FAIL %s (esperado exit de proteccion %s)\n' "$name" "$expect" >&2
    fail=1
  fi
}

# pid ppid pcpu rss comm args
check tts 0 316607 316593 937 5540700 python python /tmp/clonar-bloques.py
check chatter 0 1 1 1 10000 python python -c chatterbox
check blender 0 2 1 100 200000 blender blender -b escena.blend -a
check ffmpeg 0 3 1 10 10000 ffmpeg ffmpeg -i in.mp4 out.mp4
check mcp 1 4 1 0 15000 python /path/mcp-for-blender
check doble 1 5 1 0 9996 python3 python3 /home/fravelz/.local/bin/doble-clic
check electron 1 6 1 14 600000 electron /usr/lib/electron43/electron --type=renderer

exit "$fail"
