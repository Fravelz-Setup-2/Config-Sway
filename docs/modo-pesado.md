# Modo pesado (Sway)

Toggle para renders / TTS: sube el CPU, apaga chrome del escritorio y no mata el trabajo (voz, Blender, ffmpeg). El mismo comando restaura.

**Atajo:** `Super+Shift+p` → Rofi (Activar / Restaurar). Sin confirmación: `modo-pesado --now`.

## Dónde vive

| Repo | Destino |
|------|---------|
| `.config/scripts/modo-pesado.sh` | `~/.local/bin/modo-pesado` (symlink vía `update.sh`) |
| `.config/rofi/scripts/modo-pesado.sh` | menú Rofi |
| `.config/rofi/styles/_core/modo-pesado.rasi` | estilo (colores de `palette.rasi`) |
| `.config/scripts/modo-pesado-test.sh` | self-test de protección |
| `scripts/modo-pesado-root` | `/usr/local/sbin/modo-pesado-root` (sudo) |
| `scripts/setup-modo-pesado.sh` | instala helper + sudoers |

## Aplicar

```bash
./update.sh
sudo ./scripts/setup-modo-pesado.sh   # una vez (helper de root)
```

En esta máquina el helper ya está instalado. `update.sh` solo sincroniza usuario y el atajo; no pide sudo.

## Qué hace al activar

- CPU: gobernador `performance`, EPP `performance`, `min_perf_pct=70`, `swappiness=1`, wifi power save off.
- Nice `-5` al trabajo protegido (cmdline chatterbox / python pesado / blender / ffmpeg).
- Nice `+19` a Electron de Cursor (no lo mata).
- Para: waybar, swaync, fondo, applets, fcitx5, escuchas, Drift headless ocioso, Docker si no hay contenedores.
- No para: Sway, PipeWire, Cursor como proceso, MCP, red, earlyoom.
- Tras activar no usa `notify-send` (despertaría swaync).

Estado: `~/.cache/modo-pesado/` y `/run/modo-pesado/`. `modo-pesado status` informa. `modo-pesado gpu` sube el suelo de la iGPU (Eevee); el perfil por defecto es CPU.
