#!/usr/bin/env bash
# Install desktop apps that come straight from their vendor, plus fonts
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

# latest_tag OWNER/REPO  prints the newest release without its leading v.
latest_tag() {
  curl -fsSLI --connect-timeout 20 -o /dev/null -w '%{url_effective}' "https://github.com/$1/releases/latest" \
    | sed -nE 's#.*/tag/v?([^/]+)$#\1#p' || true
}

# Chrome and VS Code Insiders add their own apt repo, so apt updates them afterwards.
install_deb google-chrome-stable '' https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
if [[ $DRY_RUN != 1 ]]; then
  echo 'code-insiders code-insiders/add-microsoft-repo boolean true' | sudo debconf-set-selections
fi
install_deb code-insiders '' https://update.code.visualstudio.com/latest/linux-deb-x64/insider

# These have no apt repo. Running this step again (update-all does) picks up new versions.
# Vesktop is a deb rather than a Flatpak so editors can still show Discord activity.
v="$(latest_tag Vencord/Vesktop)"
if [[ -n $v ]]; then
  install_deb vesktop "$v" "https://github.com/Vencord/Vesktop/releases/download/v$v/vesktop_${v}_amd64.deb"
else warn "could not find the latest Vesktop release"; fi

v="$(latest_tag anomalyco/opencode)"
if [[ -n $v ]]; then
  install_deb opencode "$v" "https://github.com/anomalyco/opencode/releases/download/v$v/opencode-desktop-linux-amd64.deb"
else warn "could not find the latest OpenCode release"; fi

# Google's apt repo stopped at Antigravity 1.x; the current deb is only linked from the download page.
url="$(curl -fsSL -A 'Mozilla/5.0' https://antigravity.google/download/linux \
  | grep -oE 'https://storage\.googleapis\.com/antigravity-public/antigravity-hub/[0-9.]+-[0-9]+/linux-x64/Antigravity\.deb' | head -n1 || true)"
if [[ -n $url ]]; then
  install_deb antigravity-app "$(sed -E 's#.*/antigravity-hub/([0-9.]+)-.*#\1#' <<<"$url")" "$url"
else warn "Antigravity's download link has changed; get the deb from https://antigravity.google/download"; fi

# Pen ships as a 550 MB archive. Its sandbox helper must belong to root to start on Ubuntu.
install_pen() {
  # /tmp is in memory, which is no place for an archive this size.
  local tmp; tmp="$(mktemp -d -p /var/tmp)"
  if fetch https://www.pen.dev/download/Pen-linux-x64.tar.gz "$tmp/pen.tar.gz" \
    && mkdir "$tmp/pen" && tar -xzf "$tmp/pen.tar.gz" -C "$tmp/pen" --strip-components=1 && [[ -x $tmp/pen/pen ]]; then
    sudo rm -rf /opt/pen
    sudo mv "$tmp/pen" /opt/pen
    sudo chown -R root:root /opt/pen
    sudo chmod 0755 /opt/pen
    sudo chmod 4755 /opt/pen/chrome-sandbox
  else
    warn "Pen was not installed; get it from https://www.pen.dev/downloads"
  fi
  rm -rf "$tmp"
}
if [[ ! -x /opt/pen/pen || ${UPDATE_PEN:-0} == 1 ]]; then
  info "Installing Pen"
  run install_pen
fi

if [[ ! -x $HOME/.local/zed-preview.app/bin/zed ]]; then
  run_installer "Zed Preview" https://zed.dev/install.sh ZED_CHANNEL=preview
fi

info "Flathub apps"
run sudo flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
while read -r app; do
  run sudo flatpak install --system -y --noninteractive flathub "$app" </dev/null || warn "Flatpak $app was not installed"
done < <(read_list flatpak.txt)

fonts="$HOME/.local/share/fonts"
install_nerd_font() {
  local tmp; tmp="$(mktemp -d)"
  mkdir -p "$fonts/CaskaydiaCove"
  if fetch https://github.com/ryanoasis/nerd-fonts/releases/latest/download/CascadiaCode.tar.xz "$tmp/f.tar.xz"; then
    tar -xJf "$tmp/f.tar.xz" -C "$fonts/CaskaydiaCove"
  else warn "CaskaydiaCove Nerd Font was not installed"; fi
  rm -rf "$tmp"
}
install_google_sans() {
  mkdir -p "$fonts/GoogleSansFlex"
  fetch 'https://raw.githubusercontent.com/google/fonts/main/ofl/googlesansflex/GoogleSansFlex%5BROND,opsz,slnt,wdth,wght%5D.ttf' \
    "$fonts/GoogleSansFlex/GoogleSansFlex.ttf" || warn "Google Sans Flex was not installed"
}
if ! compgen -G "$fonts/CaskaydiaCove/*.ttf" >/dev/null; then info "CaskaydiaCove Nerd Font"; run install_nerd_font; fi
if [[ ! -s $fonts/GoogleSansFlex/GoogleSansFlex.ttf ]]; then info "Google Sans Flex"; run install_google_sans; fi
if have fc-cache; then run fc-cache -f "$fonts"; fi
