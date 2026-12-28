#!/usr/bin/env bash
# Upgrade the system and install everything in lists/apt.txt
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

# Ubuntu's own Docker packages conflict with Docker's.
mapfile -t old < <(installed_matching docker.io docker-compose docker-compose-v2 docker-doc docker-buildx podman-docker containerd runc)
if ((${#old[@]})); then
  apt_guard remove "${old[@]}"
  run sudo apt-get remove -y "${old[@]}"
fi

apt_guard dist-upgrade
run sudo env DEBIAN_FRONTEND=noninteractive apt-get dist-upgrade -y

mapfile -t pkgs < <(read_list apt.txt)
[[ $DRY_RUN == 1 ]] || apt_guard install "${pkgs[@]}"
apt_install "${pkgs[@]}"
