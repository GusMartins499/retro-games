#!/usr/bin/env bash
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RA_ID="org.libretro.RetroArch"
RA_DIR="$HOME/.var/app/$RA_ID/config/retroarch"
PCSX2_ID="net.pcsx2.PCSX2"
PCSX2_DIR="$HOME/.var/app/$PCSX2_ID/config/PCSX2"
PCSX2_OLD_DIR="$HOME/.config/PCSX2"
PCSX2_BIOS="scph39001.bin"
ESDE_DIR="$HOME/ES-DE"
ESDE_APPIMAGE="$HOME/Applications/ES-DE_x64.AppImage"
ESDE_RELEASES="https://gitlab.com/api/v4/projects/es-de%2Femulationstation-de/releases?per_page=1"
CORES_URL="https://buildbot.libretro.com/nightly/linux/x86_64/latest"
CORES=(pcsx_rearmed mednafen_psx_hw snes9x mupen64plus_next)
SYSTEMS=(psx snes n64 ps2)

log() { printf '\033[1;32m==>\033[0m %s\n' "$*"; }

install_retroarch() {
  log "RetroArch (Flatpak)"
  flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
  flatpak install --user -y --noninteractive flathub "$RA_ID"
}

install_pcsx2() {
  log "PCSX2 (Flatpak)"
  flatpak install --user -y --noninteractive flathub "$PCSX2_ID"
  # o Flatpak do PCSX2 não enxerga a home: libera as ROMs e o repositório
  flatpak override --user --filesystem="$HOME/ROMs:ro" --filesystem="$REPO" "$PCSX2_ID"
}

install_cores() {
  log "Cores: ${CORES[*]}"
  mkdir -p "$RA_DIR/cores"
  local tmp core
  tmp="$(mktemp -d)"
  for core in "${CORES[@]}"; do
    [[ -f "$RA_DIR/cores/${core}_libretro.so" ]] && continue
    curl -fsSL -o "$tmp/$core.zip" "$CORES_URL/${core}_libretro.so.zip"
    unzip -oq "$tmp/$core.zip" -d "$RA_DIR/cores"
  done
  rm -rf "$tmp"
}

install_esde() {
  log "ES-DE (AppImage)"
  [[ -x "$ESDE_APPIMAGE" ]] && return
  local url
  url="$(curl -fsSL "$ESDE_RELEASES" | python3 -c '
import json, sys
links = json.load(sys.stdin)[0]["assets"]["links"]
print(next(l["url"] for l in links if l["name"] == "ES-DE_x64.AppImage"))
')"
  mkdir -p "$(dirname "$ESDE_APPIMAGE")"
  curl -fsSL -o "$ESDE_APPIMAGE" "$url"
  chmod +x "$ESDE_APPIMAGE"
}

set_retroarch_option() {
  local key="$1" value="$2" file="$RA_DIR/retroarch.cfg"
  touch "$file"
  if grep -q "^$key = " "$file"; then
    sed -i "s|^$key = .*|$key = \"$value\"|" "$file"
  else
    printf '%s = "%s"\n' "$key" "$value" >> "$file"
  fi
}

configure_retroarch() {
  log "RetroArch: saves e states em $REPO"
  mkdir -p "$RA_DIR" "$REPO/saves" "$REPO/states"
  [[ -d "$RA_DIR/saves" ]] && cp -rn "$RA_DIR/saves/." "$REPO/saves/"
  [[ -d "$RA_DIR/states" ]] && cp -rn "$RA_DIR/states/." "$REPO/states/"
  set_retroarch_option savefile_directory "$REPO/saves"
  set_retroarch_option savestate_directory "$REPO/states"
  set_retroarch_option sort_savefiles_enable true
  set_retroarch_option sort_savestates_enable true
}

configure_pcsx2() {
  log "PCSX2: memory cards e states em $REPO"
  mkdir -p "$PCSX2_DIR/bios" "$PCSX2_DIR/inis" "$REPO/saves/PCSX2/memcards" "$REPO/states/PCSX2"
  # aproveita BIOS e memory cards de uma instalação antiga (PCSX2 1.x nativo)
  [[ -d "$PCSX2_OLD_DIR/bios" ]] && cp -rn "$PCSX2_OLD_DIR/bios/." "$PCSX2_DIR/bios/"
  [[ -d "$PCSX2_OLD_DIR/memcards" ]] && cp -rn "$PCSX2_OLD_DIR/memcards/." "$REPO/saves/PCSX2/memcards/"
  [[ -d "$PCSX2_DIR/memcards" ]] && cp -rn "$PCSX2_DIR/memcards/." "$REPO/saves/PCSX2/memcards/"
  python3 - "$PCSX2_DIR/inis/PCSX2.ini" "$REPO" "$HOME/ROMs/ps2" "$PCSX2_BIOS" <<'PY'
import configparser, sys
path, repo, roms, bios = sys.argv[1:]
ini = configparser.ConfigParser(interpolation=None)
ini.optionxform = str
ini.read(path)
pad = {
    "Type": "DualShock2",
    "Up": "SDL-0/DPadUp", "Right": "SDL-0/DPadRight",
    "Down": "SDL-0/DPadDown", "Left": "SDL-0/DPadLeft",
    "Triangle": "SDL-0/FaceNorth", "Circle": "SDL-0/FaceEast",
    "Cross": "SDL-0/FaceSouth", "Square": "SDL-0/FaceWest",
    "Select": "SDL-0/Back", "Start": "SDL-0/Start",
    "L1": "SDL-0/LeftShoulder", "R1": "SDL-0/RightShoulder",
    "L2": "SDL-0/+LeftTrigger", "R2": "SDL-0/+RightTrigger",
    "L3": "SDL-0/LeftStick", "R3": "SDL-0/RightStick",
    "LUp": "SDL-0/-LeftY", "LRight": "SDL-0/+LeftX",
    "LDown": "SDL-0/+LeftY", "LLeft": "SDL-0/-LeftX",
    "RUp": "SDL-0/-RightY", "RRight": "SDL-0/+RightX",
    "RDown": "SDL-0/+RightY", "RLeft": "SDL-0/-RightX",
    "Analog": "SDL-0/Guide",
    "LargeMotor": "SDL-0/LargeMotor", "SmallMotor": "SDL-0/SmallMotor",
}
settings = {
    "UI": {"SettingsVersion": "1", "SetupWizardIncomplete": "false"},
    "Folders": {"MemoryCards": f"{repo}/saves/PCSX2/memcards",
                "Savestates": f"{repo}/states/PCSX2"},
    "Filenames": {"BIOS": bios},
    "GameList": {"RecursivePaths": roms},
    "InputSources": {"SDL": "true"},
    "Pad1": pad,
}
for section, values in settings.items():
    if not ini.has_section(section):
        ini.add_section(section)
    for key, value in values.items():
        # não sobrescreve o que foi mudado depois pela interface, exceto as pastas
        if section in ("Folders", "GameList") or not ini.has_option(section, key):
            ini.set(section, key, value)
with open(path, "w") as f:
    ini.write(f)
PY
}

link_dir() {
  local target="$1" link="$2"
  mkdir -p "$target" "$(dirname "$link")"
  if [[ -L "$link" ]]; then
    ln -sfn "$target" "$link"
    return
  fi
  if [[ -d "$link" ]]; then
    cp -rn "$link/." "$target/"
    mv "$link" "$link.bak-$(date +%Y%m%d%H%M%S)"
  fi
  ln -s "$target" "$link"
}

configure_esde() {
  log "ES-DE: settings e gamelists em $REPO/es-de"
  link_dir "$REPO/es-de/settings" "$ESDE_DIR/settings"
  link_dir "$REPO/es-de/gamelists" "$ESDE_DIR/gamelists"
}

create_rom_dirs() {
  log "Pastas de ROMs em ~/ROMs"
  local system
  for system in "${SYSTEMS[@]}"; do
    mkdir -p "$HOME/ROMs/$system"
  done
}

create_desktop_entry() {
  log "Atalho do ES-DE no menu"
  mkdir -p "$HOME/.local/share/applications"
  cat > "$HOME/.local/share/applications/es-de.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=ES-DE
Comment=Biblioteca de jogos retrô
Exec=$ESDE_APPIMAGE
Icon=applications-games
Categories=Game;
Terminal=false
EOF
}

install_retroarch
install_pcsx2
install_cores
install_esde
configure_retroarch
configure_pcsx2
configure_esde
create_rom_dirs
create_desktop_entry
log "Pronto. Coloque as ROMs em ~/ROMs/{psx,snes,n64,ps2} e abra o ES-DE."
