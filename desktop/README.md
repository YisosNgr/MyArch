# Mi escritorio Arch

Referencia del **10 de diciembre de 2026**. Hyprland 0.57.2-3, Caelestia Shell 2.5.0-1, Caelestia CLI 1.1.3-1 y Quickshell 0.3.2.r11.g9b0f339-1. El [inventario instalado](packages/installed.tsv) guarda 1.231 versiones. Las listas de raíces explícitas distinguen los 136 paquetes disponibles en repositorios oficiales y los 33 restantes.

| Atajo | Ventana |
| --- | --- |
| F7 | Desktop Engine V1 · temas y recuperación |
| F8 | Desktop Engine V2 · monitores, aplicaciones y mando |
| F9 | Desktop Engine V3 alfa · iconos y distribución |
| F10 | Controles de Hyprland y mando Xbox |

Hyprland identifica las pantallas físicas por modelo. Los perfiles de Caelestia se aplican por conector.

Las guías usan Qt/PySide6. Se abren flotantes en el workspace activo, con menú lateral y tamaño inicial de 960 × 760. La misma tecla, Esc o el botón de cierre las cierran. F7–F9 funcionan con el contenido JSON local y su hoja de estilo QSS.

## Preparar desde el clon

Desde la raíz de MyArch, elige un directorio **nuevo** para la salida. El comando prepara un árbol con la estructura del directorio personal. Se puede inspeccionar antes de activar cualquier archivo.

```bash
./scripts/stage-desktop.sh /tmp/myarch-escritorio
```

Para el escritorio completo, indica también la ruta al repositorio privado [Desktop Engine](https://github.com/YisosNgr/desktop-engine). Se necesita acceso de lectura y la revisión `b466ccc1e0494020c884daeeeb0314a2a2deb7d3` (rama `codex/v3-desktop-surface`). En este modo se requiere la distribución de Caelestia Shell 2.5.0-1 bajo `/etc/xdg/quickshell/caelestia`.

```bash
./scripts/stage-desktop.sh /tmp/myarch-con-nexus "/ruta/al/repositorio/Desktop Engine"
rsync -ani /tmp/myarch-con-nexus/home/ "$HOME/"
```

La segunda orden muestra las diferencias con tu cuenta. En el equipo de destino, guarda una copia de los archivos afectados y copia los componentes que hayas revisado desde `home/`. Revisa especialmente los conectores, modos, autostart, aplicaciones y reglas de Hyprland **antes** de recargar la configuración. Los comandos de preparación se han probado en directorios aislados.

### Qué contiene

- `home/.config/` contiene las reglas de ventana y teclado de Hyprland, las guías, el esquema Lavender, los ajustes por monitor, Fish, Foot, Starship, Fastfetch, Neovim, Fuzzel, GTK, Thunar, Qt y las unidades del mando y de Steam.
- `home/.local/` incluye el selector de estilos de terminal y los lanzadores de Steam Big Picture y multimedia con sus módulos Python. Los cinco estilos de Foot se conservan bajo `.local/share/myarch/terminal-foot/`.
- La preparación con Desktop Engine monta el shell desde el paquete de Caelestia, los parches de la revisión fijada y `caelestia-overlay/`. Conserva los paneles de Nexus, el calendario, el planificador y los componentes de Pomodoro. Los archivos derivados de Caelestia mantienen su [licencia GPL](caelestia-overlay/LICENSE). Los recursos del motor se recuperan desde su repositorio de origen con sus licencias.
- `engine-home/` aporta el lanzador de Desktop Manager y las rutas del servicio Xbox. El motor queda en `~/.local/share/myarch/desktop-engine-runtime/`. Para el mando se necesita acceso al dispositivo y a uinput. Su servicio espera `evdev==2.0.0`, `pyudev==0.24.4` y `dbus-next==0.2.3` en `~/.local/share/desktop-engine/controller-venv/`. La preparación deja la instalación de dependencias y la habilitación de servicios a cargo del destino.
- `profiles/` contiene los cinco perfiles personales de Desktop Engine. En una instalación nueva, impórtalos desde Desktop Manager o con `desktopctl profiles import ARCHIVO.json`. En el equipo de referencia, DP-1 (Philips) usa Original, DP-3 (ARZOPA) usa Emilia superior y DP-2 (LG vertical) usa Jan. Desde Desktop Manager elige el perfil, marca su conector junto a **Aplicar** y revisa el plan. El motor genera un diario nuevo con las rutas del equipo de destino.
- Para conectar LifeOS en tu propia sesión, configura `MYARCH_LIFEOS_URL` (portal), `MYARCH_LIFEOS_CLOUD_ORIGIN` (origen HTTPS), `MYARCH_LIFEOS_STORAGE_ORIGIN` (nombre del origen en el almacenamiento local de Zen) y `MYARCH_LIFEOS_PLANNER_SSH` (destino SSH). Introduce las credenciales en el equipo que va a usarlas.

## Recuperación

La copia exacta de los archivos admitidos por el capturador viaja en el bundle privado de MyArch. Conserva los tres PDF como documentos independientes de las ventanas F7–F9. Los objetos que el filtro excluye por privacidad aparecen en el informe local. Consulta [la guía de instalación y recuperación](../docs/INSTALLATION.md) para importar ese bundle. La restauración integral en una segunda máquina física sigue pendiente.
