#!/usr/bin/env bash
# Configura nombre para mostrar, usuario y contraseña en sesión Live-USB (100 % en RAM).
set -euo pipefail

if ! grep -qw "boot=live" /proc/cmdline && [[ ! -d /run/live/medium ]]; then
  echo "Solo permitido en sesión Live-USB." >&2
  exit 1
fi

IFS= read -r FULLNAME || true
IFS= read -r USERNAME || true
IFS= read -r PASSWORD || true

if [[ -z "${USERNAME}" ]] || [[ ! "${USERNAME}" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
  echo "Nombre de usuario inválido." >&2
  exit 1
fi

if [[ -z "${PASSWORD}" ]]; then
  echo "La contraseña no puede estar vacía." >&2
  exit 1
fi

FULLNAME="${FULLNAME:-$USERNAME}"
FULLNAME="${FULLNAME//:/ }"

if [[ "${USERNAME}" == "ancor" ]]; then
  usermod -c "${FULLNAME}" ancor
  printf 'ancor:%s\n' "${PASSWORD}" | chpasswd
  mkdir -p /home/ancor/.config
  touch /home/ancor/.config/.ancor_live_user_done
  chown ancor:ancor /home/ancor/.config/.ancor_live_user_done
  exit 0
fi

if ! id "${USERNAME}" >/dev/null 2>&1; then
  useradd -m -s /bin/bash -G sudo,audio,video,plugdev,netdev -c "${FULLNAME}" "${USERNAME}"
else
  usermod -c "${FULLNAME}" "${USERNAME}"
fi

printf '%s:%s\n' "${USERNAME}" "${PASSWORD}" | chpasswd

USER_HOME="$(getent passwd "${USERNAME}" | cut -d: -f6)"
mkdir -p "${USER_HOME}/.config"
cp -an /etc/skel/. "${USER_HOME}/" 2>/dev/null || true
touch "${USER_HOME}/.config/.ancor_live_user_done"

for d in "${USER_HOME}/Escritorio" "${USER_HOME}/Desktop"; do
  mkdir -p "${d}"
  cp -f /usr/share/applications/instalar-ancor-os.desktop "${d}/instalar-ancor-os.desktop"
  chmod +x "${d}/instalar-ancor-os.desktop"
done

chown -R "${USERNAME}:${USERNAME}" "${USER_HOME}"

mkdir -p /etc/lightdm/lightdm.conf.d
cat > /etc/lightdm/lightdm.conf.d/50-ancor-autologin.conf << EOF
[Seat:*]
autologin-user=${USERNAME}
autologin-user-timeout=0
user-session=xfce
EOF

systemctl restart lightdm
