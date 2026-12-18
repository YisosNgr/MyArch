#!/usr/bin/env bash
# Materialize the published desktop in a new directory for inspection.
set -euo pipefail
if (( $# < 1 || $# > 2 )); then
    echo 'Uso: scripts/stage-desktop.sh DIRECTORIO_NUEVO [REPO_DESKTOP_ENGINE]' >&2
    exit 2
fi
root=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
target=$(realpath -m -- "$1")
mkdir -- "$target"   # Refuse to merge with an existing directory.
cp -a -- "$root/desktop/home" "$target/home"
if (( $# == 2 )); then
    revision=b466ccc1e0494020c884daeeeb0314a2a2deb7d3
    engine=$(realpath -- "$2")
    tmp=$(mktemp -d)
    trap 'rm -r -- "$tmp"' EXIT
    git -C "$engine" archive "$revision" | tar -x -C "$tmp"
    shell="$target/home/.config/quickshell/caelestia"
    mkdir -p -- "$(dirname -- "$shell")"
    "$tmp/tools/stage-caelestia.sh" --horizontal-prototype "$shell"
    for pair in 'Overlay:modules' 'Indicator:modules/bar/components' 'Bindings:modules/nexus/pages' 'Panel:modules/nexus/pages'; do
        cp -- "$tmp/controller/DesktopEngineController${pair%%:*}.qml" "$shell/${pair#*:}/"
    done
    cp -a -- "$root/desktop/caelestia-overlay/." "$shell/"
    runtime="$target/home/.local/share/myarch/desktop-engine-runtime"
    mkdir -p -- "$runtime"
    cp -a -- "$tmp/." "$runtime/"
    cp -a -- "$root/desktop/engine-home/." "$target/home/"
fi
printf 'Perfil preparado en %s/home\n' "$target"
