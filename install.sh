#!/usr/bin/env bash
# Sets up Ubuntu 26.10 on my ThinkPad T490s, and only there. Safe to run again at any time.
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

usage() {
  cat <<EOF
Usage: ./install.sh [options] [step...]

With no step, every step runs in this order:
$(for f in "$ROOT"/steps/*.sh; do printf '  %-12s %s\n' "$(basename "$f" .sh | cut -d- -f2-)" "$(sed -n '2s/^# //p' "$f")"; done)

Options:
  -n, --dry-run   show what would change, change nothing
  -y, --yes       don't ask before removing snaps and packages
  -h, --help      show this help
EOF
}

steps=()
while (($#)); do
  case "$1" in
    -n | --dry-run) DRY_RUN=1 ;;
    -y | --yes) ASSUME_YES=1 ;;
    -h | --help) usage; exit 0 ;;
    -*) usage >&2; die "unknown option $1" ;;
    *) steps+=("$1") ;;
  esac
  shift
done

# SKIP_MODEL_CHECK=1 exists only to test the scripts in a virtual machine.
model="$(cat /sys/class/dmi/id/product_version 2>/dev/null || true)"
[[ $model == 'ThinkPad T490s' || ${SKIP_MODEL_CHECK:-0} == 1 ]] \
  || die "this setup is only for the ThinkPad T490s, not '${model:-unknown}'"
[[ $EUID -ne 0 ]] || die "run this as your normal user; it asks for sudo when needed"
# shellcheck disable=SC1091
source /etc/os-release
[[ ${ID:-} == ubuntu ]] || die "this is for Ubuntu, not ${PRETTY_NAME:-this system}"
[[ ${VERSION_ID:-} == 26.10 ]] || warn "written and tested for Ubuntu 26.10; this is ${VERSION_ID:-unknown}"

files=()
if ((${#steps[@]} == 0)); then
  files=("$ROOT"/steps/*.sh)
else
  for s in "${steps[@]}"; do
    match=("$ROOT"/steps/[0-9][0-9]-"$s".sh)
    [[ -f ${match[0]} ]] || { usage >&2; die "unknown step '$s'"; }
    files+=("${match[0]}")
  done
fi

: >"$WARN_LOG"
if [[ $DRY_RUN != 1 ]]; then
  sudo -v
  # Keep sudo alive through long downloads.
  while kill -0 "$$" 2>/dev/null; do sudo -n true 2>/dev/null || true; sleep 50; done >/dev/null 2>&1 &
  keepalive=$!
  trap 'kill "$keepalive" 2>/dev/null || true' EXIT
fi

for f in "${files[@]}"; do
  name="$(basename "$f" .sh | cut -d- -f2-)"
  printf '\n%s[%s]%s\n' "$B" "$name" "$Z"
  bash "$f" || die "step '$name' failed. Fix the problem above, then continue with: ./install.sh $name"
done

echo
if [[ -s $WARN_LOG ]]; then
  printf '%sFinished, with these left to look at:%s\n' "$B" "$Z"; sed 's/^/  - /' "$WARN_LOG"
else
  info "Finished"
fi
info "Restart the laptop to pick up the new shell, groups and desktop settings."
