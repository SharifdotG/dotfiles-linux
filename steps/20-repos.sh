#!/usr/bin/env bash
# Add the official Docker, Mozilla, GitHub, Node and Claude repos
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
# shellcheck disable=SC1091
source /etc/os-release

run sudo apt-get update
apt_install ca-certificates curl gnupg

# add_key NAME URL [FINGERPRINT]
add_key() {
  local tmp ext=asc
  KEY="/etc/apt/keyrings/$1.asc"
  if [[ $DRY_RUN == 1 ]]; then printf '  [dry-run] fetch the %s signing key\n' "$1"; return 0; fi
  tmp="$(mktemp)"
  fetch "$2" "$tmp" || die "could not download the $1 signing key"
  grep -q 'BEGIN PGP' "$tmp" || ext=gpg
  if [[ -n ${3:-} ]] && ! gpg --show-keys --with-colons "$tmp" 2>/dev/null | grep -q "^fpr:.*:$3:"; then
    rm -f "$tmp"; die "the $1 signing key does not match its published fingerprint"
  fi
  KEY="/etc/apt/keyrings/$1.$ext"
  write_root "$KEY" <"$tmp"
  rm -f "$tmp"
}

# add_repo NAME URI SUITE COMPONENTS  uses the key fetched just before it.
add_repo() {
  info "Repo: $1"
  write_root "/etc/apt/sources.list.d/$1.sources" <<EOF
Types: deb
URIs: $2
Suites: $3
Components: $4
Architectures: amd64
Signed-By: $KEY
EOF
}

add_key docker https://download.docker.com/linux/ubuntu/gpg 9DC858229FC7DD38854AE2D88D81803C0EBFCD88
add_repo docker https://download.docker.com/linux/ubuntu "$VERSION_CODENAME" stable

add_key mozilla https://packages.mozilla.org/apt/repo-signing-key.gpg 35BAA0B33E9EB396F59CA838C0BA5CE6DC6315A3
add_repo mozilla https://packages.mozilla.org/apt mozilla main

add_key github-cli https://cli.github.com/packages/githubcli-archive-keyring.gpg
add_repo github-cli https://cli.github.com/packages stable main

add_key nodesource https://deb.nodesource.com/gpgkey/nodesource.gpg.key
add_repo nodesource https://deb.nodesource.com/node_24.x nodistro main

# The claude-desktop package manages these exact two paths itself, so use its names.
info "Repo: claude-desktop"
add_key claude-desktop https://downloads.claude.ai/claude-desktop/key.asc 31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE
run sudo mv "$KEY" /usr/share/keyrings/claude-desktop-archive-keyring.asc
write_root /etc/apt/sources.list.d/claude-desktop.list <<'EOF'
deb [arch=amd64,arm64 signed-by=/usr/share/keyrings/claude-desktop-archive-keyring.asc] https://downloads.claude.ai/claude-desktop/apt/stable stable main
EOF

# Prefer these repos over Ubuntu's older gh and nodejs.
write_root /etc/apt/preferences.d/vendor-repos.pref <<'EOF'
Package: *
Pin: origin packages.mozilla.org
Pin-Priority: 1000

Package: gh
Pin: origin cli.github.com
Pin-Priority: 900

Package: nodejs
Pin: origin deb.nodesource.com
Pin-Priority: 900
EOF

run sudo apt-get update
