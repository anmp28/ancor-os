#!/usr/bin/env bash
set -euo pipefail

# Ejecutar únicamente en sesión Live-USB
if ! grep -qw "boot=live" /proc/cmdline && [[ ! -d /run/live/medium ]]; then
  exit 0
fi

# Desactivar automontaje de Thunar/gvfs en Live para no tocar discos internos
if command -v xfconf-query >/dev/null 2>&1; then
  xfconf-query -c thunar-volman -p /automount-drives/enabled -n -t bool -s false || true
  xfconf-query -c thunar-volman -p /automount-media/enabled -n -t bool -s false || true
  xfconf-query -c thunar-volman -p /autobrowse/enabled -n -t bool -s false || true
fi

# Asegurar agente Polkit activo (lxpolkit en Debian 13 Trixie)
if command -v lxpolkit >/dev/null 2>&1 && ! pgrep -x lxpolkit >/dev/null 2>&1; then
  lxpolkit >/dev/null 2>&1 &
fi

# Crear acceso directo único "Instalar Ancor OS" en el escritorio Live
if command -v xdg-user-dirs-update >/dev/null 2>&1; then
  xdg-user-dirs-update || true
fi
DESKTOP_DIR="$(xdg-user-dir DESKTOP 2>/dev/null || echo "${HOME}/Desktop")"
mkdir -p "${DESKTOP_DIR}"

rm -f "${HOME}/Desktop/install-debian.desktop" "${HOME}/Escritorio/install-debian.desktop" "${DESKTOP_DIR}/install-debian.desktop"

SRC_DESKTOP="/usr/share/applications/instalar-ancor-os.desktop"
DST_DESKTOP="${DESKTOP_DIR}/instalar-ancor-os.desktop"

if [[ -f "${SRC_DESKTOP}" ]]; then
  cp -f "${SRC_DESKTOP}" "${DST_DESKTOP}"
  chmod +x "${DST_DESKTOP}"
  if command -v gio >/dev/null 2>&1; then
    gio set "${DST_DESKTOP}" metadata::trusted true || true
  fi
fi

sleep 1
exec /usr/local/bin/ancor-welcome.py
