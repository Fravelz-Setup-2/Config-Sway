#!/bin/bash
# ~/.config/scripts/modo-pesado.sh → ~/.local/bin/modo-pesado
set -euo pipefail

CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/modo-pesado"
ACTIVE="$CACHE/active"
USER_STATE="$CACHE/user.state"
RUNTIME="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/modo-pesado"
PIDFILE="$RUNTIME/protected.pids"
DRY=0

log() {
  mkdir -p "$CACHE"
  printf '%s %s\n' "$(date -Iseconds)" "$*" >>"$CACHE/last.log"
}

notify() {
  printf 'modo-pesado: %s\n' "$1"
  log "$1"
  if [[ "${NOTIFY_SEND:-1}" == 1 ]]; then
    command -v notify-send >/dev/null 2>&1 && notify-send "modo-pesado" "$1" || true
  fi
}

record() {
  local line=$1
  grep -qxF "$line" "$USER_STATE" 2>/dev/null && return 0
  printf '%s\n' "$line" >>"$USER_STATE"
}

is_protected_line() {
  # args: pid ppid pcpu rss comm args...
  local pid=$1 ppid=$2 pcpu=$3 rss=$4 comm=$5
  shift 5
  local args="$*"
  case "$args" in
    *clonar-bloques.py*|*clonar-partes.py*|*chatterbox*|*Chatterbox*) return 0 ;;
  esac
  case "$comm" in
    blender|ffmpeg) return 0 ;;
    python*|Python*)
      if (( rss >= 500000 || pcpu >= 15 )); then return 0; fi
      ;;
  esac
  return 1
}

collect_protected() {
  mkdir -p "$RUNTIME"
  : >"$PIDFILE"
  local pid ppid pcpu rss comm args
  while read -r pid ppid pcpu rss comm args; do
    pcpu=${pcpu%.*}
    if is_protected_line "$pid" "$ppid" "$pcpu" "$rss" "$comm" "$args"; then
      printf '%s\n' "$pid" >>"$PIDFILE"
      printf '%s\n' "$ppid" >>"$PIDFILE"
    fi
  done < <(ps -eo pid=,ppid=,pcpu=,rss=,comm=,args=)
  sort -u "$PIDFILE" -o "$PIDFILE"
}

protected_cpu_hot() {
  local pid pcpu
  while read -r pid; do
    pcpu=$(ps -o pcpu= -p "$pid" 2>/dev/null | awk '{print int($1+0)}' || true)
    if (( pcpu >= 50 )); then
      return 0
    fi
  done <"$PIDFILE"
  return 1
}

in_protected() {
  local pid=$1
  grep -qx "$pid" "$PIDFILE"
}

say() {
  printf '%s\n' "$*"
}

mask_user() {
  local unit=$1
  if systemctl --user is-active --quiet "$unit" || systemctl --user is-enabled --quiet "$unit" 2>/dev/null; then
    if (( DRY )); then say "mask $unit"; return; fi
    systemctl --user mask --runtime --now "$unit" || true
    systemctl --user stop "$unit" 2>/dev/null || true
    record "masked $unit"
  fi
}

unmask_user() {
  local unit=$1
  systemctl --user unmask --runtime "$unit" 2>/dev/null || true
  systemctl --user start "$unit" 2>/dev/null || true
}

# Shebang scripts show up as "python3 /ruta", not as "/ruta".
cmd_matches_prefix() {
  local args=$1 prefix=$2
  [[ "$args" == "$prefix"* || "$args" == *" $prefix"* ]]
}

kill_cmd_prefix() {
  local prefix=$1 pid args killed=0
  for pid in $(pgrep -f -- "$prefix" || true); do
    args=$(tr '\0' ' ' < "/proc/$pid/cmdline" || true)
    cmd_matches_prefix "$args" "$prefix" || continue
    in_protected "$pid" && continue
    if (( DRY )); then say "kill $pid $args"; killed=1; continue; fi
    kill "$pid" 2>/dev/null || true
    killed=1
  done
  if (( killed && ! DRY )); then
    record "respawn $prefix"
  fi
}

renice_cursor_scope() {
  local pid cg ni
  if (( ! DRY )); then
    [[ -f "$CACHE/nices" ]] || : >"$CACHE/nices"
  fi
  for pid in /proc/[0-9]*; do
    pid=${pid#/proc/}
    [[ -r /proc/$pid/cgroup ]] || continue
    cg=$(cat "/proc/$pid/cgroup" || true)
    [[ "$cg" == *app-cursor-* ]] || continue
    in_protected "$pid" && continue
    ni=$(ps -o ni= -p "$pid" 2>/dev/null | tr -d ' ' || true)
    [[ -n "$ni" ]] || continue
    if (( DRY )); then say "renice +19 $pid (era $ni)"; continue; fi
    grep -q "^$pid " "$CACHE/nices" 2>/dev/null && continue
    renice -n 19 -p "$pid" >/dev/null 2>&1 || true
    printf '%s %s\n' "$pid" "$ni" >>"$CACHE/nices"
  done
}

restore_nices() {
  local pid ni
  [[ -f "$CACHE/nices" ]] || return 0
  while read -r pid ni; do
    renice -n "$ni" -p "$pid" >/dev/null 2>&1 || true
  done <"$CACHE/nices"
  rm -f "$CACHE/nices"
}

stop_if_running() {
  local name=$1
  if pgrep -x "$name" >/dev/null; then
    if (( DRY )); then say "pkill -x $name"; return; fi
    pkill -x "$name" || true
    record "pkill_was $name"
  fi
}

# Chrome y escuchas. No mata el trabajo (TTS, blender, ffmpeg, MCP, Cursor).
stop_idle() {
  stop_if_running waybar
  mask_user swaync.service
  stop_if_running swaync
  stop_if_running swaync-client
  if pgrep -x swaybg >/dev/null; then
    if (( DRY )); then say "killall swaybg"; else
      killall swaybg || true
      record swaybg
    fi
  fi
  stop_if_running nm-applet
  stop_if_running flameshot
  if pgrep -x fcitx5 >/dev/null; then
    if (( DRY )); then say "fcitx5 off"
    else
      fcitx5-remote -e >/dev/null 2>&1 || true
      pkill -x fcitx5 >/dev/null 2>&1 || true
      record fcitx5
    fi
  fi
  kill_cmd_prefix "$HOME/.local/bin/doble-clic"
  kill_cmd_prefix "$HOME/.config/scripts/mineways-no-urgent.sh"
  stop_if_running playerctld
  mask_user gvfs-mtp-volume-monitor.service
  mask_user gvfs-udisks2-volume-monitor.service
  mask_user at-spi-dbus-bus.service
  mask_user xdg-desktop-portal-gtk.service
  mask_user xdg-desktop-portal-wlr.service
  if ps -C drift -o args= 2>/dev/null | grep -q -- '--headless'; then
    local pcpu
    pcpu=$(ps -C drift -o pcpu= | awk '{s+=int($1)} END{print s+0}')
    if (( pcpu < 15 )); then
      if (( DRY )); then say "flatpak kill org.cutwire.Drift"
      else
        local cwd
        cwd=$(readlink "/proc/$(pgrep -n -x drift)/cwd" || echo "$HOME")
        flatpak kill org.cutwire.Drift || true
        record "drift $cwd"
      fi
    fi
  fi
}

apply_user() {
  local gpu=$1
  mkdir -p "$CACHE"
  if [[ ! -f "$ACTIVE" ]]; then
    : >"$USER_STATE"
  else
    [[ -f "$USER_STATE" ]] || : >"$USER_STATE"
  fi
  collect_protected
  say "protegidos:"
  if [[ -s "$PIDFILE" ]]; then
    while read -r pid; do
      ps -o pid=,pcpu=,rss=,args= -p "$pid" || true
    done <"$PIDFILE"
  else
    say "(ninguno)"
  fi
  if (( DRY )); then
    say "sudo modo-pesado-root ${gpu}"
    stop_idle
    renice_cursor_scope
    return 0
  fi
  notify "activando"
  if ! sudo -n /usr/local/sbin/modo-pesado-root "$gpu"; then
    notify "No pude subir el CPU. El modo no se activó."
    exit 1
  fi
  sudo -n /usr/local/sbin/modo-pesado-root extras || true
  NOTIFY_SEND=0
  stop_idle
  renice_cursor_scope
  printf '%s\n' "$gpu" >"$ACTIVE"
  notify "activo. Super+Shift+p restaura. Sin aviso gráfico para no despertar swaync."
}

start_waybar() {
  local cfg="$HOME/.config/waybar/config-sway.jsonc"
  [[ -f "$cfg" ]] || cfg="$HOME/.config/waybar/config.jsonc"
  waybar -c "$cfg" >/dev/null 2>&1 &
}

revert_user() {
  [[ -f "$USER_STATE" ]] || true
  restore_nices
  if [[ -f "$USER_STATE" ]]; then
    local kind rest
    while read -r kind rest; do
      case "$kind" in
        masked) unmask_user "$rest" ;;
        pkill_was)
          case "$rest" in
            waybar) start_waybar ;;
            nm-applet) nm-applet >/dev/null 2>&1 & ;;
            flameshot) flameshot >/dev/null 2>&1 & ;;
          esac
          ;;
        swaybg) bash "$HOME/.config/scripts/setwallpaper.sh" ;;
        fcitx5) bash "$HOME/.config/scripts/teclado-session-env.sh" ;;
        respawn) "$rest" >/dev/null 2>&1 & ;;
        drift) (cd "$rest" && flatpak run --command=drift org.cutwire.Drift --headless --mcp-port 4731 >/dev/null 2>&1 &) ;;
      esac
    done <"$USER_STATE"
  fi
  sudo -n /usr/local/sbin/modo-pesado-root revert
  rm -f "$ACTIVE" "$USER_STATE" "$PIDFILE"
  notify "restaurado"
}

status() {
  if [[ -f "$ACTIVE" ]]; then
    say "activo: $(cat "$ACTIVE")"
  else
    say "inactivo"
  fi
  say "gov=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor) epp=$(cat /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference) min_perf=$(cat /sys/devices/system/cpu/intel_pstate/min_perf_pct)"
  local z t
  for z in /sys/class/thermal/thermal_zone*; do
    t=$(cat "$z/temp" 2>/dev/null || echo 0)
    say "$(basename "$z")=$((t / 1000))C"
  done
}

main() {
  local arg=${1:-} confirm=0
  case "$arg" in
    status) status; exit 0 ;;
    --dry-run) DRY=1; arg= ;;
    --now) arg= ;;
    --refresh)
      [[ -f "$ACTIVE" ]] || { say "inactivo"; exit 1; }
      collect_protected
      NOTIFY_SEND=0
      stop_idle
      renice_cursor_scope
      sudo -n /usr/local/sbin/modo-pesado-root extras || true
      notify "escuchas extra apagados"
      exit 0
      ;;
    --self-test) "$HOME/.config/scripts/modo-pesado-test.sh"; exit $? ;;
    "") confirm=1 ;;
  esac
  if (( confirm )); then
    local menu="$HOME/.config/rofi/scripts/modo-pesado.sh"
    [[ -x "$menu" ]] || { printf 'falta %s\n' "$menu" >&2; exit 1; }
    exec "$menu"
  fi
  if [[ -f "$ACTIVE" ]]; then
    if (( DRY )); then say "revert"; exit 0; fi
    revert_user
    exit 0
  fi
  case "$arg" in
    ""|cpu) apply_user apply ;;
    gpu) apply_user apply-gpu ;;
    *) printf 'uso: modo-pesado [gpu|status|--dry-run]\n' >&2; exit 2 ;;
  esac
}

if [[ "${MODO_PESADO_SOURCE_ONLY:-}" == 1 ]]; then
  return 0 2>/dev/null || exit 0
fi
main "$@"
