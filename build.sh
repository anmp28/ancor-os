#!/usr/bin/env bash
# ==============================================================================
# Ancor OS — Compilación aislada con Debian 13 (Trixie) live-build (amd64)
# Trabaja 100 % dentro de su propia carpeta de proyecto sin tocar el anfitrión.
# Genera identidad visual SVG y PNG nítida de fábrica sin archivos externos.
# ==============================================================================
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="${PROJECT_DIR}/build_work"
OUT_DIR="${PROJECT_DIR}/out"
ISO_NAME="ancor-os-1.0-amd64.iso"

if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERROR] Ejecuta este script como root: sudo ./build.sh" >&2
  exit 1
fi

for cmd in lb debootstrap xorriso mksquashfs python3; do
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    echo "[ERROR] Falta '${cmd}'. Instala en Debian/Ubuntu:" >&2
    echo "sudo apt update && sudo apt install -y live-build debootstrap xorriso squashfs-tools python3" >&2
    exit 1
  fi
done

echo "=== Preparando entorno aislado en ${WORK_DIR} ==="
mkdir -p "${WORK_DIR}" "${OUT_DIR}"

cleanup_on_exit() {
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

# Limpiar compilación previa únicamente dentro de build_work/ (preserva cache/)
if [[ -d "${WORK_DIR}/config" ]] || [[ -d "${WORK_DIR}/chroot" ]]; then
  lb clean
fi

# Configuración live-build para Debian 13 (Trixie) amd64 híbrido BIOS + UEFI
lb config \
  --mode debian \
  --distribution trixie \
  --architectures amd64 \
  --archive-areas "main contrib non-free non-free-firmware" \
  --binary-images iso-hybrid \
  --bootloaders "syslinux,grub-efi" \
  --uefi-secure-boot disable \
  --apt-recommends false \
  --debian-installer none \
  --firmware-binary false \
  --firmware-chroot true \
  --memtest none \
  --iso-application "Ancor OS" \
  --iso-publisher "Ancor OS Project" \
  --iso-volume "ANCOR_OS_LIVE" \
  --bootappend-live "boot=live components locales=es_ES.UTF-8 keyboard-layouts=es hostname=ancor-os username=ancor quiet splash"

cp -a "${PROJECT_DIR}/config/." "${WORK_DIR}/config/"

chmod +x "${WORK_DIR}/config/hooks/normal/"*.hook.chroot
chmod +x "${WORK_DIR}/config/includes.chroot/usr/local/bin/"*
chmod +x "${WORK_DIR}/config/includes.chroot/lib/live/config/"*

# ==============================================================================
# Generación automática de identidad visual SVG + PNG de fábrica
# ==============================================================================
BRAND_DIR="${WORK_DIR}/config/includes.chroot/usr/share/ancor-os"
ICON_PNG_DIR="${WORK_DIR}/config/includes.chroot/usr/share/icons/hicolor/128x128/apps"
ICON_SVG_DIR="${WORK_DIR}/config/includes.chroot/usr/share/icons/hicolor/scalable/apps"
mkdir -p "${BRAND_DIR}" "${ICON_PNG_DIR}" "${ICON_SVG_DIR}"
mkdir -p "${WORK_DIR}/config/includes.binary/boot/grub" "${WORK_DIR}/config/includes.binary/isolinux"

cat > "${BRAND_DIR}/logo.svg" << 'EOF'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256">
  <defs>
    <linearGradient id="bg" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#0f172a"/>
      <stop offset="100%" stop-color="#1e293b"/>
    </linearGradient>
    <linearGradient id="cyan" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#38bdf8"/>
      <stop offset="100%" stop-color="#0284c7"/>
    </linearGradient>
  </defs>
  <circle cx="128" cy="128" r="116" fill="url(#bg)" stroke="url(#cyan)" stroke-width="10"/>
  <circle cx="128" cy="70" r="16" fill="none" stroke="#38bdf8" stroke-width="10"/>
  <line x1="128" y1="86" x2="128" y2="188" stroke="#e2e8f0" stroke-width="12" stroke-linecap="round"/>
  <line x1="94" y1="114" x2="162" y2="114" stroke="#e2e8f0" stroke-width="10" stroke-linecap="round"/>
  <path d="M74 146 A54 54 0 0 0 182 146" fill="none" stroke="url(#cyan)" stroke-width="12" stroke-linecap="round"/>
</svg>
EOF

cat > "${BRAND_DIR}/wallpaper.svg" << 'EOF'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1920 1080">
  <defs>
    <linearGradient id="sky" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#060b16"/>
      <stop offset="55%" stop-color="#0f172a"/>
      <stop offset="100%" stop-color="#0b1324"/>
    </linearGradient>
    <radialGradient id="glow" cx="50%" cy="48%" r="46%">
      <stop offset="0%" stop-color="#0ea5e9" stop-opacity="0.22"/>
      <stop offset="60%" stop-color="#0284c7" stop-opacity="0.06"/>
      <stop offset="100%" stop-color="#0f172a" stop-opacity="0"/>
    </radialGradient>
  </defs>
  <rect width="1920" height="1080" fill="url(#sky)"/>
  <rect width="1920" height="1080" fill="url(#glow)"/>
  <circle cx="960" cy="540" r="240" fill="none" stroke="#38bdf8" stroke-opacity="0.16" stroke-width="2"/>
  <circle cx="960" cy="540" r="360" fill="none" stroke="#0ea5e9" stroke-opacity="0.08" stroke-width="2"/>
</svg>
EOF

cp -f "${BRAND_DIR}/logo.svg" "${BRAND_DIR}/icon.svg"
cp -f "${BRAND_DIR}/logo.svg" "${ICON_SVG_DIR}/ancor-os.svg"

render_factory_pngs() {
  if command -v rsvg-convert >/dev/null 2>&1; then
    echo "[BRANDING] Renderizando PNG nítidos con rsvg-convert..."
    rsvg-convert -w 256 -h 256 "${BRAND_DIR}/logo.svg" -o "${BRAND_DIR}/logo.png"
    rsvg-convert -w 128 -h 128 "${BRAND_DIR}/icon.svg" -o "${BRAND_DIR}/icon.png"
    rsvg-convert -w 1920 -h 1080 "${BRAND_DIR}/wallpaper.svg" -o "${BRAND_DIR}/wallpaper.png"
    rsvg-convert -w 640 -h 480 "${BRAND_DIR}/wallpaper.svg" -o "${WORK_DIR}/config/bootloaders/isolinux/splash.png"
    return 0
  fi

  echo "[BRANDING] Renderizando gráficos vectoriales PNG con Python AA..."
  python3 - "${BRAND_DIR}" "${WORK_DIR}/config/bootloaders/isolinux/splash.png" << 'PYEOF'
import math, os, struct, sys, zlib

brand_dir, splash_path = sys.argv[1], sys.argv[2]

def write_png(filename, width, height, rgba):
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
        raw.extend(rgba[y * stride : (y + 1) * stride])
    with open(filename, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        f.write(chunk(b"IHDR", struct.pack("!IIBBBBB", width, height, 8, 6, 0, 0, 0)))
        f.write(chunk(b"IDAT", zlib.compress(bytes(raw), 6)))
        f.write(chunk(b"IEND", b""))

def clamp(v, lo=0.0, hi=1.0):
    return lo if v < lo else (hi if v > hi else v)

def mix(c1, c2, t):
    return (
        c1[0] + (c2[0] - c1[0]) * t,
        c1[1] + (c2[1] - c1[1]) * t,
        c1[2] + (c2[2] - c1[2]) * t,
        c1[3] + (c2[3] - c1[3]) * t,
    )

def seg_dist(px, py, ax, ay, bx, by):
    vx, vy = bx - ax, by - ay
    wx, wy = px - ax, py - ay
    l2 = vx * vx + vy * vy
    t = clamp((wx * vx + wy * vy) / l2) if l2 > 0 else 0.0
    dx, dy = px - (ax + t * vx), py - (ay + t * vy)
    return math.hypot(dx, dy)

def render_emblem(size, path):
    buf = bytearray(size * size * 4)
    s = size / 256.0
    for y in range(size):
        for x in range(size):
            px, py = (x + 0.5) / s, (y + 0.5) / s
            d_outer = math.hypot(px - 128.0, py - 128.0)
            col = (0.0, 0.0, 0.0, 0.0)
            if d_outer <= 122.0:
                bg = mix((15, 23, 42, 255), (30, 41, 59, 255), clamp((px + py) / 512.0))
                edge_alpha = clamp(121.5 - d_outer)
                ring_alpha = clamp(1.0 - abs(d_outer - 116.0) / 5.2)
                ring_col = mix((56, 189, 248, 255), (2, 132, 199, 255), clamp((px + py) / 512.0))
                col = (bg[0], bg[1], bg[2], 255.0 * edge_alpha)
                if ring_alpha > 0:
                    col = mix(col, ring_col, ring_alpha)

                # Aro superior del ancla
                d_top = abs(math.hypot(px - 128.0, py - 70.0) - 16.0)
                a_top = clamp(5.5 - d_top)
                if a_top > 0:
                    col = mix(col, (56, 189, 248, 255), a_top)

                # Eje vertical y travesaño
                d_vert = seg_dist(px, py, 128.0, 86.0, 128.0, 188.0)
                d_bar = seg_dist(px, py, 94.0, 114.0, 162.0, 114.0)
                a_shaft = clamp(6.0 - min(d_vert, d_bar))
                if a_shaft > 0:
                    col = mix(col, (226, 232, 240, 255), a_shaft)

                # Arco inferior en cian
                if py >= 146.0:
                    d_arc = abs(math.hypot(px - 128.0, py - 146.0) - 54.0)
                    a_arc = clamp(6.2 - d_arc)
                    if a_arc > 0:
                        col = mix(col, (56, 189, 248, 255), a_arc)

            idx = (y * size + x) * 4
            buf[idx : idx + 4] = bytes(int(clamp(c, 0, 255)) for c in col)
    write_png(path, size, size, buf)

def render_wallpaper(w, h, path):
    buf = bytearray(w * h * 4)
    cx, cy = w * 0.5, h * 0.48
    max_r = min(w, h) * 0.72
    ring1 = min(w, h) * 0.22
    ring2 = min(w, h) * 0.34
    for y in range(h):
        ty = y / max(1, h - 1)
        base_r = 7.0 + 11.0 * (1.0 - abs(ty - 0.5) * 1.4)
        base_g = 12.0 + 18.0 * (1.0 - abs(ty - 0.5) * 1.4)
        base_b = 26.0 + 30.0 * (1.0 - abs(ty - 0.5) * 1.4)
        dy = y - cy
        row_off = y * w * 4
        for x in range(w):
            dx = x - cx
            dist = math.hypot(dx, dy)
            glow = max(0.0, 1.0 - dist / max_r) ** 2.2
            r = base_r + 14.0 * glow
            g = base_g + 125.0 * glow * 0.45
            b = base_b + 195.0 * glow * 0.55
            if abs(dist - ring1) < 1.3:
                r += 16.0; g += 44.0; b += 64.0
            elif abs(dist - ring2) < 1.1:
                r += 8.0; g += 22.0; b += 34.0
            idx = row_off + x * 4
            buf[idx] = int(min(255, r))
            buf[idx + 1] = int(min(255, g))
            buf[idx + 2] = int(min(255, b))
            buf[idx + 3] = 255
    write_png(path, w, h, buf)

render_emblem(256, os.path.join(brand_dir, "logo.png"))
render_emblem(128, os.path.join(brand_dir, "icon.png"))
render_wallpaper(1280, 720, os.path.join(brand_dir, "wallpaper.png"))
render_wallpaper(640, 480, splash_path)
PYEOF
}

render_factory_pngs

cp -f "${BRAND_DIR}/icon.png" "${ICON_PNG_DIR}/ancor-os.png"
cp -f "${WORK_DIR}/config/bootloaders/isolinux/splash.png" "${WORK_DIR}/config/bootloaders/grub-pc/splash.png"
cp -f "${WORK_DIR}/config/bootloaders/isolinux/splash.png" "${WORK_DIR}/config/includes.binary/isolinux/splash.png"
cp -f "${WORK_DIR}/config/bootloaders/isolinux/splash.png" "${WORK_DIR}/config/includes.binary/boot/grub/splash.png"

echo "=== Compilando imagen ISO híbrida de Ancor OS (Debian 13 Trixie) ==="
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
echo "COMPILACIÓN COMPLETADA"
echo "ISO:    ${OUT_DIR}/${ISO_NAME}"
echo "SHA256: ${OUT_DIR}/${ISO_NAME}.sha256"
cat "${OUT_DIR}/${ISO_NAME}.sha256"
echo "=============================================================================="
