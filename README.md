<h1 align="center">Config Sway</h1>

<p align="center">
  <img src="assets/readme-hero.png" alt="Escritorio Sway: Waybar, Kitty y el mapa de puntos del sistema" width="100%">
</p>

<p align="center">Dotfiles de Sway con atajos al estilo Hyprland.</p>

Waybar, Rofi y temas. `./.config/` y `./home/` son lo que se copia al sistema. En un Arch vacío, `./install.sh` deja el escritorio y el login listos.

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/licencia-Apache--2.0-blue" alt="Licencia Apache 2.0"></a>
</p>

<p align="center">
  <a href="https://skillicons.dev">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://skillicons.dev/icons?i=linux,bash&theme=dark&perline=6">
      <source media="(prefers-color-scheme: light)" srcset="https://skillicons.dev/icons?i=linux,bash&theme=light&perline=6">
      <img alt="Linux, Bash" src="https://skillicons.dev/icons?i=linux,bash&perline=6">
    </picture>
  </a>
</p>

## Características

- Sway, Waybar, Rofi y temas con wallpaper.
- `install.sh` instala el desktop, SDDM astronaut, OMZ, yay y aplica los dotfiles.
- `update.sh` vuelve a sincronizar solo lo gestionado por este repo.

> [!NOTE]
> En un Arch vacío el script pide sudo, red y git. No lo ejecutes como root.

## Tecnologías

- **Sway** — el compositor.
- **Bash** — `install.sh` y `update.sh`.
- **Temas** — colores y fondo en `./.config/themes/`.

## Inicio rápido

```bash
./install.sh
sudo reboot
```

> [!IMPORTANT]
> Tras `./install.sh` hay que reiniciar y entrar por SDDM a la sesión Sway.

## Uso

Flags útiles: `--no-sddm`, `--no-yay`, `--no-omz`, `--no-calc`. `--memory` añade earlyoom y zram.

```bash
./update.sh
./update.sh --backup
```

> [!TIP]
> `update.sh` vuelve a sincronizar cuando el repo ya está aplicado. `--backup` guarda copia antes de tocar `$HOME`.

> [!WARNING]
> `update.sh` usa `rsync --delete` solo sobre lo marcado como gestionado. Sin `--backup` no crea copia.

## Contribuir

> [!CAUTION]
> `install.sh` instala paquetes y cambia el login. En una máquina que ya usas, mira las flags antes.

Issues y pull requests en este repositorio.

## Licencia

Apache-2.0. El texto está en [LICENSE](LICENSE).

## Documentación

- [Estabilidad de memoria](docs/estabilidad-memoria.md)
- [Modo pesado](docs/modo-pesado.md)
