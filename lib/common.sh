# shellcheck shell=bash
# Shared helpers. Every step sources this file.
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export ROOT
export DRY_RUN="${DRY_RUN:-0}" ASSUME_YES="${ASSUME_YES:-0}"
export WARN_LOG="${WARN_LOG:-${TMPDIR:-/tmp}/dotfiles-warnings.$(id -u).log}"
BACKUP_DIR="${BACKUP_DIR:-$HOME/.local/state/dotfiles/backup-$(date +%Y%m%d-%H%M%S)}"
export BACKUP_DIR

# Removing any of these means losing the desktop, the network or the ability to boot.
PROTECTED=(
  ubuntu-desktop-minimal ubuntu-minimal ubuntu-session gdm3 gnome-shell gnome-control-center
  nautilus network-manager linux-generic grub-efi-amd64-signed shim-signed systemd sudo apt
)

if [[ -t 1 ]]; then B=$'\e[1m' BLUE=$'\e[34m' YEL=$'\e[33m' RED=$'\e[31m' Z=$'\e[0m'; else B='' BLUE='' YEL='' RED='' Z=''; fi
info() { printf '%s==>%s %s\n' "$BLUE" "$Z" "$*"; }
warn() { printf '%swarning:%s %s\n' "$YEL" "$Z" "$*" >&2; printf '%s\n' "$*" >>"$WARN_LOG"; }
die() { printf '%serror:%s %s\n' "$RED$B" "$Z" "$*" >&2; exit 1; }

# run CMD...  executes it, or only prints it with --dry-run.
run() {
  if [[ $DRY_RUN == 1 ]]; then printf '  [dry-run] %s\n' "$*"; else "$@"; fi
}

# write_root FILE  writes stdin to a root-owned file.
write_root() {
  if [[ $DRY_RUN == 1 ]]; then cat >/dev/null; printf '  [dry-run] write %s\n' "$1"; return; fi
  sudo install -d -m 0755 "$(dirname "$1")"
  sudo tee "$1" >/dev/null
  sudo chmod 0644 "$1"
}

confirm() {
  [[ $ASSUME_YES == 1 || $DRY_RUN == 1 ]] && return 0
  local reply
  read -r -p "$1 [y/N] " reply </dev/tty || return 1
  [[ $reply == [yY]* ]]
}

# read_list FILE  prints entries without comments and blank lines.
read_list() { sed -e 's/[[:space:]]*#.*$//' "$ROOT/lists/$1" | awk 'NF'; }

have() { command -v "$1" >/dev/null 2>&1; }

# pkg_version PKG  prints the installed version, or nothing.
pkg_version() {
  dpkg-query -W -f='${db:Status-Abbrev}|${Version}\n' "$1" 2>/dev/null | awk -F'|' '$1 ~ /^.i/ {print $2; exit}' || true
}

# installed_matching GLOB...  prints installed packages matching the globs.
installed_matching() {
  dpkg-query -W -f='${db:Status-Abbrev}|${Package}\n' "$@" 2>/dev/null | awk -F'|' '$1 ~ /^.i/ {print $2}' | sort -u || true
}

apt_install() { run sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@"; }

# apt_guard ACTION...  simulates an apt-get action and stops if it would remove
# a protected package.
apt_guard() {
  local plan removed pkg
  plan="$(LC_ALL=C apt-get -s "$@")" || die "apt could not work out: apt-get $*"
  removed="$(awk '$1 == "Remv" || $1 == "Purg" {print $2}' <<<"$plan" | sort -u)"
  for pkg in "${PROTECTED[@]}"; do
    if grep -qxF -- "$pkg" <<<"$removed"; then
      die "refusing 'apt-get $*': it would remove $pkg"
    fi
  done
}

# fetch URL FILE
fetch() { curl -fsSL --retry 3 --connect-timeout 20 "$1" -o "$2"; }

# install_deb PKG VERSION URL  installs a vendor .deb unless that version is in place.
# An empty VERSION means "only install when missing" (the package updates itself through apt).
install_deb() {
  local pkg="$1" version="$2" url="$3" current tmp
  current="$(pkg_version "$pkg")"
  if [[ -n $current && ( -z $version || ${current%%-*} == "${version%%-*}" ) ]]; then
    info "$pkg $current is current"; return 0
  fi
  info "Installing $pkg ${version:-(latest)}"
  if [[ $DRY_RUN == 1 ]]; then printf '  [dry-run] download and install %s\n' "$url"; return 0; fi
  # apt reads local files as the _apt user, so the folder has to be world-readable.
  tmp="$(mktemp -d)"; chmod 0755 "$tmp"
  if fetch "$url" "$tmp/$pkg.deb" && [[ $(dpkg-deb -f "$tmp/$pkg.deb" Package) == "$pkg" ]] \
    && chmod 0644 "$tmp/$pkg.deb" && apt_install "$tmp/$pkg.deb"; then
    rm -rf "$tmp"
  else
    rm -rf "$tmp"; warn "$pkg was not installed (from $url)"
  fi
}

# run_installer NAME URL [VAR=value...] [-- args...]  runs a vendor's install script as you, never as root.
run_installer() {
  local name="$1" url="$2" tmp; shift 2
  local -a vars=()
  while (($#)) && [[ $1 != -- ]]; do vars+=("$1"); shift; done
  (($#)) && shift
  info "Installing $name"
  if [[ $DRY_RUN == 1 ]]; then printf '  [dry-run] run %s\n' "$url"; return 0; fi
  tmp="$(mktemp)"
  if fetch "$url" "$tmp" && env "${vars[@]}" bash "$tmp" "$@"; then rm -f "$tmp"; else rm -f "$tmp"; warn "$name was not installed (from $url)"; fi
}

# link_file SRC DEST  symlinks DEST to SRC, moving anything already there to the backup folder.
link_file() {
  local src="$1" dest="$2" saved
  if [[ -L $dest && $(readlink -f "$dest") == "$(readlink -f "$src")" ]]; then return 0; fi
  if [[ -e $dest || -L $dest ]]; then
    saved="$BACKUP_DIR/${dest#"$HOME"/}"
    run mkdir -p "$(dirname "$saved")"; run mv "$dest" "$saved"
    info "Backed up $dest"
  fi
  run mkdir -p "$(dirname "$dest")"
  run ln -s "$src" "$dest"
}
