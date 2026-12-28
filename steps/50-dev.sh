#!/usr/bin/env bash
# Set up Docker, PostgreSQL, Node and Python
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

info "Docker: size limits for logs and build cache, and use without sudo"
if ! cmp -s "$ROOT/etc/docker/daemon.json" /etc/docker/daemon.json; then
  write_root /etc/docker/daemon.json <"$ROOT/etc/docker/daemon.json"
  run sudo systemctl restart docker || warn "Docker did not restart; check: systemctl status docker"
fi
run sudo systemctl enable --now docker || warn "Docker is not running"
# Members of this group can become root through Docker. That is normal on a personal laptop.
run sudo usermod -aG docker "$USER"

# Port 5434 matches your existing project settings and leaves 5432 free for containers.
info "PostgreSQL 18 on port 5434, with a login for $USER"
if [[ $DRY_RUN == 1 || -d /etc/postgresql/18/main ]]; then
  if [[ $DRY_RUN == 1 || $(sudo pg_conftool -s 18 main show port) != 5434 ]]; then
    run sudo pg_conftool 18 main set port 5434
    run sudo pg_ctlcluster 18 main restart
  fi
  if [[ $DRY_RUN == 1 || -z $(cd / && sudo -u postgres psql -p 5434 -tAc "select 1 from pg_roles where rolname = '$USER'") ]]; then
    run sudo -u postgres -- createuser -p 5434 --createdb "$USER"
    run sudo -u postgres -- createdb -p 5434 --owner "$USER" "$USER"
  fi
else
  warn "PostgreSQL has no 18/main cluster; create one with: sudo pg_createcluster 18 main --start"
fi

export NPM_CONFIG_PREFIX="$HOME/.local" PATH="$HOME/.local/bin:$PATH"
mapfile -t npm_pkgs < <(read_list npm.txt)
info "npm: ${npm_pkgs[*]}"
run npm install --global --no-fund --no-audit "${npm_pkgs[@]}" || warn "some npm packages were not installed"

if ! have uv; then run_installer uv https://astral.sh/uv/install.sh UV_NO_MODIFY_PATH=1; fi
if [[ $DRY_RUN == 1 ]] || have uv; then
  info "Python 3.14 through uv"
  run uv python install 3.14 || warn "uv could not install Python 3.14"
fi
