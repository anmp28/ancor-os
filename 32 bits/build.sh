#!/usr/bin/env bash
# ==============================================================================
# Ancor OS 1.1.0 — Script de compilación aislada con Debian live-build
# Trabaja 100% dentro de su propia carpeta de proyecto sin tocar el sistema host.
# ==============================================================================
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="${PROJECT_DIR}/build_work"
OUT_DIR="${PROJECT_DIR}/out"
ASSETS_DIR="${PROJECT_DIR}/assets"
ISO_NAME="ancor-os-1.1.0-i386.iso"

if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERROR] Ejecuta este script con privilegios de root: sudo ./build.sh" >&2
  exit 1
fi

for cmd in lb debootstrap xorriso mksquashfs python3; do
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    echo "[ERROR] Falta la dependencia '${cmd}'." >&2
    echo "Instálala en Debian/Ubuntu con: sudo apt update && sudo apt install -y live-build debootstrap xorriso squashfs-tools python3" >&2
    exit 1
  fi
done

echo "=== Preparando entorno aislado en: ${WORK_DIR} ==="
mkdir -p "${WORK_DIR}" "${OUT_DIR}" "${ASSETS_DIR}"

cleanup_on_exit() {
  # Desmonta únicamente posibles montajes chroot dentro de WORK_DIR si hubo fallo
  if [[ -d "${WORK_DIR}/chroot" ]]; then
    for mnt in dev/pts dev proc sys; do
      if mountpoint -q "${WORK_DIR}/chroot/${mnt}" 2>/dev/null; then
        umount -lf "${WORK_DIR}/chroot/${mnt}" || true
      fi
    done
  fi
}
trap cleanup_on_exit EXIT

cd "${WORK_DIR}"

# Limpiar compilación anterior solo dentro de build_work/ (conservando cache/)
if [[ -d "${WORK_DIR}/config" ]] || [[ -d "${WORK_DIR}/chroot" ]]; then
  lb clean
fi

# Configurar live-build para Debian Bookworm (Stable amd64) híbrido BIOS + UEFI
# --uefi-secure-boot disable evita el bug de Bookworm con grub-efi-amd64-signed (Protected: yes)
lb config \
  --mode debian \
  --distribution bookworm \
  --architectures i386 \
  --linux-flavours 686-pae \
  --archive-areas "main contrib non-free non-free-firmware" \
  --binary-images iso-hybrid \
  --bootloaders "syslinux" \
  --uefi-secure-boot disable \
  --apt-recommends false \
  --debian-installer none \
  --firmware-binary false \
  --firmware-chroot true \
  --memtest none \
  --iso-application "Ancor OS 32-bit 1.1.0" \
  --iso-publisher "Ancor OS Project" \
  --iso-volume "ANCOR32_1_1_0" \
  --bootappend-live "boot=live components locales=es_ES.UTF-8 keyboard-layouts=es hostname=ancor-os username=ancor quiet splash"

# Copiar configuración personalizada del proyecto dentro de build_work/config
cp -a "${PROJECT_DIR}/config/." "${WORK_DIR}/config/"

# Asegurar permisos ejecutables en hooks y scripts dentro de build_work/
chmod +x "${WORK_DIR}/config/hooks/normal/"*.hook.chroot
chmod +x "${WORK_DIR}/config/includes.chroot/usr/local/bin/"*
chmod +x "${WORK_DIR}/config/includes.chroot/lib/live/config/"*
chmod 0440 "${WORK_DIR}/config/includes.chroot/etc/sudoers.d/90-ancor-live-setup"

# ==============================================================================
# Procesar assets/ (logo.png, wallpaper.png, icon.png) con respaldo automático
# ==============================================================================
BRAND_TARGET="${WORK_DIR}/config/includes.chroot/usr/share/ancor-os"
mkdir -p "${BRAND_TARGET}"
mkdir -p "${WORK_DIR}/config/includes.chroot/usr/share/icons/hicolor/128x128/apps"

generate_fallback_png() {
  local target_file="$1"
  local kind="$2"
  python3 - "${target_file}" "${kind}" << 'PYEOF'
import struct, sys, zlib

path, kind = sys.argv[1], sys.argv[2]

def write_png(filename, width, height, rgba_bytes):
    def chunk(tag, data):
        return (
            struct.pack("!I", len(data))
            + tag
            + data
            + struct.pack("!I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )
    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw.extend(rgba_bytes[y * stride : (y + 1) * stride])
    ihdr = struct.pack("!IIBBBBB", width, height, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), 6)
    with open(filename, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        f.write(chunk(b"IHDR", ihdr))
        f.write(chunk(b"IDAT", idat))
        f.write(chunk(b"IEND", b""))

if kind == "wallpaper":
    w, h = 1280, 720
    buf = bytearray(w * h * 4)
    for y in range(h):
        t = y / (h - 1)
        r = int(12 + 16 * (1 - t))
        g = int(20 + 36 * (1 - t))
        b = int(38 + 64 * (1 - t))
        row = bytes([r, g, b, 255]) * w
        buf[y * w * 4 : (y + 1) * w * 4] = row
    write_png(path, w, h, buf)
else:
    w, h = (256, 256) if kind == "logo" else (128, 128)
    buf = bytearray(w * h * 4)
    cx, cy = w / 2.0, h / 2.0
    rad = w * 0.42
    inner = w * 0.22
    for y in range(h):
        for x in range(w):
            dx, dy = x - cx, y - cy
            d2 = dx * dx + dy * dy
            idx = (y * w + x) * 4
            if inner * inner <= d2 <= rad * rad:
                buf[idx : idx + 4] = bytes([56, 189, 248, 255])
            elif d2 < inner * inner:
                buf[idx : idx + 4] = bytes([15, 23, 42, 255])
            else:
                buf[idx : idx + 4] = bytes([0, 0, 0, 0])
    write_png(path, w, h, buf)
PYEOF
}

for asset_entry in "logo.png:logo" "wallpaper.png:wallpaper" "icon.png:icon"; do
  file_name="${asset_entry%%:*}"
  asset_kind="${asset_entry##*:}"
  if [[ -f "${ASSETS_DIR}/${file_name}" ]]; then
    echo "[ASSETS] Aplicando personalizado: assets/${file_name}"
    cp -f "${ASSETS_DIR}/${file_name}" "${BRAND_TARGET}/${file_name}"
  else
    echo "[ASSETS] No se encontró assets/${file_name}; generando respaldo automático."
    generate_fallback_png "${BRAND_TARGET}/${file_name}" "${asset_kind}"
  fi
done

cp -f "${BRAND_TARGET}/icon.png" \
  "${WORK_DIR}/config/includes.chroot/usr/share/icons/hicolor/128x128/apps/ancor-os.png"

# Splash para GRUB e ISOLINUX (si ImageMagick está disponible redimensiona a 640x480)
mkdir -p "${WORK_DIR}/config/includes.binary/boot/grub" "${WORK_DIR}/config/includes.binary/isolinux"
if command -v convert >/dev/null 2>&1; then
  convert "${BRAND_TARGET}/wallpaper.png" -resize 640x480! \
    "${WORK_DIR}/config/bootloaders/isolinux/splash.png" || true
else
  cp -f "${BRAND_TARGET}/wallpaper.png" "${WORK_DIR}/config/bootloaders/isolinux/splash.png"
fi
cp -f "${WORK_DIR}/config/bootloaders/isolinux/splash.png" "${WORK_DIR}/config/bootloaders/grub-pc/splash.png"
cp -f "${WORK_DIR}/config/bootloaders/isolinux/splash.png" "${WORK_DIR}/config/includes.binary/isolinux/splash.png"
cp -f "${WORK_DIR}/config/bootloaders/isolinux/splash.png" "${WORK_DIR}/config/includes.binary/boot/grub/splash.png"

echo "=== Compilando imagen ISO híbrida de Ancor OS 1.1.0 ==="
lb build

BUILT_ISO="$(find "${WORK_DIR}" -maxdepth 1 -type f -name '*.iso' | head -n 1)"
if [[ -z "${BUILT_ISO}" ]] || [[ ! -f "${BUILT_ISO}" ]]; then
  echo "[ERROR] No se generó la imagen ISO en ${WORK_DIR}." >&2
  exit 1
fi

mv -f "${BUILT_ISO}" "${OUT_DIR}/${ISO_NAME}"
(
  cd "${OUT_DIR}"
  sha256sum "${ISO_NAME}" > "${ISO_NAME}.sha256"
)

echo "=============================================================================="
echo "COMPILACIÓN COMPLETADA CON ÉXITO"
echo "ISO:    ${OUT_DIR}/${ISO_NAME}"
echo "SHA256: ${OUT_DIR}/${ISO_NAME}.sha256"
cat "${OUT_DIR}/${ISO_NAME}.sha256"
echo "=============================================================================="
