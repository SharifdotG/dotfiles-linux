#!/usr/bin/env bash
# One-command setup for a fresh Ubuntu: gets git, curl and this repo, then runs install.sh.
set -euo pipefail

main() {
  local dir="$HOME/dotfiles-linux"
  [[ $EUID -ne 0 ]] || { echo "Run this as your normal user, without sudo." >&2; exit 1; }
  if ! command -v git >/dev/null || ! command -v curl >/dev/null; then
    # A new system is often still updating itself, so wait for apt to be free.
    sudo apt-get -o DPkg::Lock::Timeout=600 update
    sudo apt-get -o DPkg::Lock::Timeout=600 install -y git curl
  fi
  if [[ -d $dir/.git ]]; then
    git -C "$dir" pull --ff-only || echo "Could not update $dir; carrying on with the copy that is there." >&2
  else
    git clone https://github.com/SharifdotG/dotfiles-linux.git "$dir"
  fi
  exec "$dir/install.sh" "$@"
}

main "$@"
