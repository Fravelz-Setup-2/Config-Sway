#!/usr/bin/env bash
# Confirmación Rofi. Enter sobre la primera opción activa o restaura.
set -euo pipefail

theme="$HOME/.config/rofi/styles/_core/modo-pesado.rasi"
bg="$HOME/.config/rofi/images/arch-linux-2.webp"
active="$HOME/.cache/modo-pesado/active"
# shellcheck source=/dev/null
source "$HOME/.config/scripts/rofi-replace.sh"

if [[ -f "$active" ]]; then
  accion="Restaurar"
  prompt="activo"
  mesg="El modo pesado está activo. Restaurar devuelve la barra, los menús y el gobernador."
else
  accion="Activar"
  prompt="inactivo"
  mesg="Sube el CPU y apaga la barra y los menús. El trabajo pesado sigue en marcha."
fi
cancelar="Cancelar"

rofi_cmd() {
  local -a args=(
    rofi -dmenu
    -p "$prompt"
    -mesg "$mesg"
    -theme "$theme"
  )
  if [[ -f "$bg" ]]; then
    args+=(-theme-str "inputbar { background-image: url(\"$bg\", width); }")
  fi
  "${args[@]}"
}

logdir="$HOME/.cache/modo-pesado"
mkdir -p "$logdir"
rofi_replace
chosen="$(printf '%s\n' "$accion" "$cancelar" | rofi_cmd || true)"
chosen="${chosen%"${chosen##*[![:space:]]}"}"
printf '%s chosen=[%s]\n' "$(date -Iseconds)" "$chosen" >>"$logdir/last.log"
case "$chosen" in
  "$accion") exec "$HOME/.local/bin/modo-pesado" --now ;;
  *) exit 0 ;;
esac
