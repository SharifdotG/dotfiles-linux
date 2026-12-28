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

if have code-insiders; then
  info "VS Code extensions"
  installed="$(code-insiders --list-extensions 2>/dev/null | tr '[:upper:]' '[:lower:]' || true)"
  while read -r ext; do
    grep -qxiF "$ext" <<<"$installed" && continue
    run code-insiders --install-extension "$ext" </dev/null >/dev/null || warn "VS Code extension $ext was not installed"
  done < <(read_list vscode-extensions.txt)
fi
