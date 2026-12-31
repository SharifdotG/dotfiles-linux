#!/usr/bin/env bash
# Apply the GNOME, dock and terminal settings
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

have gsettings || die "gsettings is missing; is this a desktop install?"
if [[ $DRY_RUN != 1 && -z ${DBUS_SESSION_BUS_ADDRESS:-} ]]; then
  die "run this step from a terminal inside your desktop session"
fi

# set_key SCHEMA[:PATH] KEY VALUE  skips settings this GNOME version doesn't have.
set_key() { run gsettings set "$1" "$2" "$3" 2>/dev/null || warn "setting $1 $2 was not applied"; }

while read -r schema key value; do set_key "$schema" "$key" "$value"; done < <(read_list gsettings.txt)

# Ptyxis keeps its look in a profile with its own id.
profile=5f0c2a7e8d3b4c6f9a1e7b2d4c8f0a63
p="org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$profile/"
set_key "$p" label "'Default'"
set_key "$p" palette "'Catppuccin Latte'"
set_key "$p" limit-scrollback true
set_key "$p" scrollback-lines 100000
set_key org.gnome.Ptyxis profile-uuids "['$profile']"
set_key org.gnome.Ptyxis default-profile-uuid "'$profile'"

# Snap's two GNOME extensions stay installed (they ship with the dock), so turn them off.
off=()
for ext in snapd-prompting@canonical.com snapd-search-provider@canonical.com web-search-provider@ubuntu.com; do
  [[ -d /usr/share/gnome-shell/extensions/$ext ]] && off+=("'$ext'")
done
if ((${#off[@]})); then
  set_key org.gnome.shell disabled-extensions "[$(IFS=,; echo "${off[*]}")]"
fi

# Pin whichever of these apps are installed, in this order.
favs=()
for pattern in 'google-chrome*' 'org.gnome.Nautilus' 'org.gnome.Ptyxis' 'com.microsoft.VSCodeInsiders' 'dev.zed.Zed*' '*[Cc]laude*' 'org.telegram.desktop' 'vesktop'; do
  for dir in "$HOME/.local/share/applications" /var/lib/flatpak/exports/share/applications /usr/share/applications; do
    match="$(compgen -G "$dir/$pattern.desktop" | grep -v url-handler | sort | head -n1 || true)"
    if [[ -n $match ]]; then favs+=("'$(basename "$match")'"); break; fi
  done
done
if ((${#favs[@]})); then set_key org.gnome.shell favorite-apps "[$(IFS=,; echo "${favs[*]}")]"; fi

if have google-chrome-stable; then
  run xdg-settings set default-web-browser google-chrome.desktop || warn "Chrome is not the default browser yet"
fi
