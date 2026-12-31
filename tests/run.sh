#!/usr/bin/env bash
# Static checks. Changes nothing. Needs: shellcheck zsh jq python3 desktop-file-utils
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
fail=0
check() { local name="$1"; shift; if out="$("$@" 2>&1)"; then echo "ok    $name"; else echo "FAIL  $name"; printf '%s\n' "$out" | sed 's/^/      /'; fail=1; fi; }

check "shellcheck" shellcheck -x -S warning install.sh setup.sh lib/*.sh steps/*.sh tests/*.sh home/.local/bin/{cprun,update-all}
check "nop" python3 -c 'import ast; ast.parse(open("home/.local/bin/nop").read())'
check "zsh syntax" zsh -n home/.zshenv home/.zshrc
while IFS= read -r -d '' f; do check "json $f" jq empty "$f"; done < <(find home seed etc -name '*.json' -print0)
check "toml" python3 -c 'import tomllib; tomllib.load(open("home/.config/starship.toml","rb"))'
check "git config" git config --file home/.config/git/config --list
check "desktop files" desktop-file-validate home/.local/share/applications/*.desktop home/.config/autostart/*.desktop

no_crlf() { ! grep -rlI $'\r' --exclude-dir=.git .; }
check "no CRLF line endings" no_crlf

no_private_data() {
  ! grep -rnIE --exclude-dir=.git --exclude=run.sh \
    -e '[A-Za-z0-9._%+-]+@(gmail|outlook|yahoo|hotmail)\.' \
    -e '(ghp|gho|github_pat|sk-ant|sk-proj|ctx7sk|xox[bp])[-_][A-Za-z0-9_-]{10,}' \
    -e 'BEGIN [A-Z ]*PRIVATE KEY' -e 'C:\\+Users' -e '"password": *"' .
}
check "no emails, tokens or Windows paths" no_private_data

if command -v apt-cache >/dev/null; then
  known() {
    local p missing=()
    for p in $(sed 's/[[:space:]]*#.*//' lists/apt.txt); do
      case "$p" in docker-* | containerd.io | claude-desktop) continue ;; esac # vendor repos
      apt-cache show "$p" >/dev/null 2>&1 || missing+=("$p")
    done
    ((${#missing[@]} == 0)) || { echo "not in the archive: ${missing[*]}"; return 1; }
  }
  check "apt package names" known
fi
exit $fail
