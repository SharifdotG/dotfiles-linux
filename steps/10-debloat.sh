#!/usr/bin/env bash
# Remove snap for good, telemetry and unused apps
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

snaps() { snap list --all 2>/dev/null | awk 'NR > 1 {print $1}' | sort -u; }

mapfile -t patterns < <(read_list debloat.txt)
mapfile -t doomed < <(installed_matching "${patterns[@]}")
# Ubuntu's firefox, thunderbird and chromium debs only install the snap. Mozilla's real deb is left alone.
for pkg in firefox thunderbird chromium-browser; do
  [[ $(pkg_version "$pkg") == *snap* ]] && doomed+=("$pkg")
done
if [[ -n $(pkg_version snapd) ]]; then doomed+=(snapd); fi

installed_snaps=''
if have snap; then installed_snaps="$(snaps)"; fi

if [[ -n $installed_snaps || ${#doomed[@]} -gt 0 ]]; then
  [[ -z $installed_snaps ]] || info "Snaps to delete, with their data: $(paste -sd' ' <<<"$installed_snaps")"
  info "Packages to purge: ${doomed[*]:-none}"
  confirm "Remove all of this? Anything saved in a snap app (such as a Firefox profile) goes too." || die "nothing was removed"
fi

# 1. Block snap before removing it, so nothing can pull it back in.
info "Blocking snapd and the snap-only debs"
write_root /etc/apt/preferences.d/no-snap.pref <<'PREF'
Package: snapd
Pin: release a=*
Pin-Priority: -10

Package: firefox firefox-locale-* thunderbird thunderbird-locale-* chromium-browser chromium-browser-l10n
Pin: release o=Ubuntu
Pin-Priority: -10
PREF

# 2. Snaps depend on each other, so keep passing over the list until it is empty.
if [[ -n $installed_snaps ]]; then
  if [[ $DRY_RUN == 1 ]]; then
    printf '  [dry-run] remove every snap\n'
  else
    for _ in 1 2 3 4 5 6; do
      mapfile -t left < <(snaps)
      ((${#left[@]})) || break
      for s in "${left[@]}"; do
        # snapd can only go once everything else has.
        [[ $s == snapd && ${#left[@]} -gt 1 ]] && continue
        sudo snap remove --purge "$s" 2>/dev/null || true
      done
    done
    [[ -z $(snaps) ]] || die "these snaps would not go: $(snaps | paste -sd' ')"
  fi
fi

# 3. Packages, in one transaction that is simulated first.
if ((${#doomed[@]})); then
  apt_guard purge "${doomed[@]}"
  run sudo env DEBIAN_FRONTEND=noninteractive apt-get purge -y "${doomed[@]}"
fi
apt_guard autoremove --purge
run sudo env DEBIAN_FRONTEND=noninteractive apt-get autoremove --purge -y

# 4. Leftover snap folders.
if [[ -z $(pkg_version snapd) ]]; then
  for dir in /snap /var/snap /var/lib/snapd /var/cache/snapd /root/snap "$HOME/snap"; do
    if sudo test -e "$dir"; then run sudo rm -rf --one-file-system "$dir"; fi
  done
fi

# 5. Ubuntu Pro can't be uninstalled without losing the desktop, so switch off its news and background jobs.
if have pro; then
  info "Silencing Ubuntu Pro"
  run sudo pro config set apt_news false || warn "could not turn off Ubuntu Pro news"
  for unit in apt-news.service esm-cache.service ua-timer.timer; do
    run sudo systemctl mask --now "$unit" || warn "could not mask $unit"
  done
fi
info "No snap, no telemetry"
