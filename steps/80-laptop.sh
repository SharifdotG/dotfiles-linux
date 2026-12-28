#!/usr/bin/env bash
# ThinkPad T490s hardware: firmware, fingerprint login and battery care
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

info "Firmware updates from Lenovo"
run sudo fwupdmgr refresh --force >/dev/null || warn "could not refresh the firmware list"
if [[ $DRY_RUN != 1 ]]; then
  # Exit code 0 means updates are waiting, 2 means there are none.
  if sudo fwupdmgr get-updates; then
    warn "firmware updates are waiting; plug in the charger and run: sudo fwupdmgr update"
  fi
fi

info "Fingerprint reader (Synaptics 06cb:00bd)"
if [[ $DRY_RUN != 1 && -t 0 ]] && ! fprintd-list "$USER" 2>/dev/null | grep -q '#[0-9]'; then
  echo "Touch the reader several times when asked."
  fprintd-enroll || warn "no fingerprint saved; try again with: fprintd-enroll"
fi
run sudo pam-auth-update --enable fprintd || warn "fingerprint login was not switched on"

# Same switch as Settings > Power > Preserve Battery Health.
info "Battery: stop charging near 80%"
run sudo busctl call org.freedesktop.UPower /org/freedesktop/UPower/devices/battery_BAT0 \
  org.freedesktop.UPower.Device EnableChargeThreshold b true >/dev/null \
  || warn "turn on Preserve Battery Health in Settings > Power"
