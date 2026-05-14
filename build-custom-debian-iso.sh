#!/usr/bin/env bash
set -euo pipefail

# build-custom-debian-iso.sh
# Gera uma ISO customizada baseada em Debian/Ubuntu Minimal com XFCE Windows-like
# e suporte VirtualBox pré-instalado.

TARGET_DISTRIBUTION="${1:-bookworm}"
TARGET_ARCH="amd64"
OUTPUT_BASE="$(pwd)/live-build"
ISO_NAME="custom-windows-like-${TARGET_DISTRIBUTION}-${TARGET_ARCH}.iso"

if [[ $EUID -ne 0 ]]; then
  echo "Execute como root ou com sudo."
  exit 1
fi

echo "[+] Host: preparando dependências..."
apt update
apt install -y live-build debootstrap squashfs-tools xorriso isolinux syslinux-common \
  git wget curl ca-certificates apt-transport-https gnupg2 software-properties-common

rm -rf "${OUTPUT_BASE}"
mkdir -p "${OUTPUT_BASE}/config/package-lists"
mkdir -p "${OUTPUT_BASE}/config/hooks"
mkdir -p "${OUTPUT_BASE}/config/includes.chroot/etc/profile.d"
mkdir -p "${OUTPUT_BASE}/config/includes.chroot/usr/local/bin"

cat > "${OUTPUT_BASE}/config/package-lists/custom.list.chroot" <<'EOF'
# Core desktop
xfce4
xfce4-goodies
lightdm
lightdm-gtk-greeter
xfce4-terminal
xfce4-taskmanager
xfce4-appfinder
xfce4-power-manager
thunar
thunar-archive-plugin
thunar-volman
ristretto
mousepad
plank
network-manager
network-manager-gnome
nitrogen
xorg
xserver-xorg-core
xserver-xorg-video-all
xserver-xorg-input-all
live-boot
live-config
firmware-linux
firmware-linux-nonfree

gnome-software
gnome-software-plugin-flatpak
flatpak
nala
sudo
curl
wget
ca-certificates
apt-transport-https
software-properties-common
unzip
zip
p7zip-full
unrar-free
virtualbox-guest-utils
virtualbox-guest-x11
virtualbox-guest-dkms
virtualbox-guest-additions-iso
linux-image-amd64
breeze-gtk
breeze-icon-theme
papirus-icon-theme
arc-theme
EOF

cat > "${OUTPUT_BASE}/config/hooks/10-windows-like.chroot" <<'EOF'
#!/usr/bin/env bash
set -e

# Configure aliases and winget wrapper
cat > /etc/profile.d/package-manager.sh <<'EOP'
alias apt='nala'
alias apt-get='nala'
alias winget='flatpak'
EOP
chmod +x /etc/profile.d/package-manager.sh

# Create a simple winget wrapper script
cat > /usr/local/bin/winget <<'EOP'
#!/usr/bin/env bash
if [[ "${1:-}" == "install" ]]; then
  shift
  flatpak install -y flathub "$@"
  exit $? 
fi
if [[ "${1:-}" == "search" ]]; then
  shift
  flatpak search "$@"
  exit $?
fi
cat <<'USAGE'
Uso: winget install <app-id>
Exemplo: winget install com.google.Chrome
USAGE
exit 1
EOP
chmod +x /usr/local/bin/winget

# Add Flathub remote if not already present
flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo || true

# Install Google Chrome from upstream .deb
wget -q -O /tmp/google-chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
if dpkg -i /tmp/google-chrome.deb 2>/dev/null; then
  true
else
  apt-get install -f -y
fi
rm -f /tmp/google-chrome.deb

# Set default browser to Chrome if installed
if [[ -x /usr/bin/google-chrome-stable ]]; then
  update-alternatives --set x-www-browser /usr/bin/google-chrome-stable || true
  update-alternatives --set gnome-www-browser /usr/bin/google-chrome-stable || true
fi

# XFCE theming defaults for /etc/skel
mkdir -p /etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml
cat > /etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml <<'EOT'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xsettings" version="1.0">
  <property name="Net/ThemeName" type="string" value="BreezeDark"/>
  <property name="Net/IconThemeName" type="string" value="Papirus-Dark"/>
  <property name="Net/ThemeVariant" type="string" value="Dark"/>
</channel>
EOT

# Create simple Thunar desktop-like default settings
mkdir -p /etc/skel/.config/Thunar
cat > /etc/skel/.config/Thunar/uca.xml <<'EOT'
<?xml version="1.0" encoding="UTF-8"?>
<actions/>
EOT

# Set up planks and panel defaults
mkdir -p /etc/skel/.config/plank/dock1
cat > /etc/skel/.config/plank/dock1/settings <<'EOT'
[PlankDockPreferences]
auto-pinning=false
hide-mode=0
launchers=xfdashboard.dockitem;thunar.dockitem;google-chrome.dockitem
EOT

# Create a Windows-like launcher in XFCE
mkdir -p /etc/skel/.local/share/applications
cat > /etc/skel/.local/share/applications/windows-menu.desktop <<'EOT'
[Desktop Entry]
Type=Application
Name=Menu
Exec=xfce4-appfinder --collapsed
Icon=applications-system
Categories=Utility;X-XFCE;Application;
EOT
EOF
chmod +x "${OUTPUT_BASE}/config/hooks/10-windows-like.chroot"

cat > "${OUTPUT_BASE}/config/includes.chroot/etc/skel/.bash_aliases" <<'EOF'
alias winget='flatpak'
alias ll='ls -alF'
alias update='sudo nala update && sudo nala upgrade -y'
EOF

cat > "${OUTPUT_BASE}/config/includes.chroot/etc/skel/.config/xfce4/terminal/terminalrc" <<'EOF'
[Configuration]
FontName=Monospace 11
ColorScheme=BlackOnWhite
EOF

cd "${OUTPUT_BASE}"

lb config \
  --distribution "${TARGET_DISTRIBUTION}" \
  --architecture "${TARGET_ARCH}" \
  --archive-areas "main contrib non-free" \
  --debian-installer live \
  --binary-images iso-hybrid \
  --bootappend-live "boot=live components quiet splash" \
  --bootloader grub \
  --firmware-binary true \
  --apt-indices true \
  --apt-recommends false

echo "[+] Executando build do live ISO..."
lb build

ISO_FILE="$(pwd)/live-image-${TARGET_ARCH}.hybrid.iso"
if [[ -f "${ISO_FILE}" ]]; then
  mv "${ISO_FILE}" "$(pwd)/../${ISO_NAME}"
  echo "[+] ISO gerada: $(pwd)/../${ISO_NAME}"
else
  echo "[!] Erro: ISO não encontrada em ${ISO_FILE}"
  exit 1
fi
