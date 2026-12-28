#!/usr/bin/env bash
# Link the config files, set git identity and make zsh the default shell
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

# home/ is linked file by file: editing the app's config edits this repo.
while IFS= read -r -d '' src; do
  link_file "$src" "$HOME/${src#"$ROOT/home/"}"
done < <(find "$ROOT/home" -type f -print0)

# seed/ is copied once, for files that the apps rewrite themselves.
while IFS= read -r -d '' src; do
  dest="$HOME/${src#"$ROOT/seed/"}"
  [[ -e $dest ]] || run install -D -m 0644 "$src" "$dest"
done < <(find "$ROOT/seed" -type f -print0)

# Ubuntu renames these two tools.
run mkdir -p "$HOME/.local/bin"
if [[ -x /usr/bin/batcat ]]; then run ln -sfn /usr/bin/batcat "$HOME/.local/bin/bat"; fi
if [[ -x /usr/bin/fdfind ]]; then run ln -sfn /usr/bin/fdfind "$HOME/.local/bin/fd"; fi

# Your name and email live in ~/.gitconfig, which is not in this public repo.
# git writes to ~/.gitconfig when it exists, so create it before setting anything.
if [[ $DRY_RUN != 1 ]]; then
  touch "$HOME/.gitconfig"
  for key in name email; do
    [[ -z $(git config --file "$HOME/.gitconfig" "user.$key" || true) ]] || continue
    var="GIT_USER_${key^^}"; value="${!var:-}"
    if [[ -z $value && -t 0 ]]; then read -r -p "Git $key: " value; fi
    if [[ -n $value ]]; then git config --file "$HOME/.gitconfig" "user.$key" "$value"
    else warn "git has no $key yet; set it with: git config --global user.$key '...'"; fi
  done
fi

if [[ $(getent passwd "$USER" | cut -d: -f7) != */zsh ]]; then
  info "Making zsh the default shell"
  run sudo chsh -s /usr/bin/zsh "$USER"
fi

vscode_missing() {
  comm -23 <(read_list vscode-extensions.txt | sort -fu) \
    <(code-insiders --list-extensions 2>/dev/null | tr '[:upper:]' '[:lower:]' | sort -fu)
}
if have code-insiders; then
  mapfile -t missing < <(vscode_missing)
  if ((${#missing[@]})); then
    info "Installing ${#missing[@]} VS Code extensions"
    run code-insiders "${missing[@]/#/--install-extension=}" </dev/null >/dev/null || true
    if [[ $DRY_RUN != 1 ]]; then
      mapfile -t missing < <(vscode_missing)
      ((${#missing[@]} == 0)) || warn "VS Code extensions not installed: ${missing[*]}"
    fi
  fi
fi
