#!/usr/bin/env bash
# Instala el helper de root del modo pesado (CPU/swappiness/wifi/Docker vacío).
# Requiere sudo. Los scripts de usuario los pone update.sh.
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$REPO_DIR/scripts/modo-pesado-root"
DEST=/usr/local/sbin/modo-pesado-root
SUDOERS=/etc/sudoers.d/modo-pesado

if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
  echo "Ejecuta: sudo $0" >&2
  exit 1
fi

USER_NAME="${SUDO_USER:-fravelz}"
[[ -f "$SRC" ]] || { echo "No existe $SRC" >&2; exit 1; }

install -Dm755 "$SRC" "$DEST"
tmp="$(mktemp)"
printf '%s ALL=(root) NOPASSWD: %s\n' "$USER_NAME" "$DEST" >"$tmp"
install -Dm440 "$tmp" "$SUDOERS"
rm -f "$tmp"
visudo -cf "$SUDOERS"
echo "OK: $DEST y $SUDOERS ($USER_NAME)."
