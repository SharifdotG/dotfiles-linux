# Read by every zsh, including scripts.
typeset -U path PATH
path=("$HOME/.local/bin" $path)
export NPM_CONFIG_PREFIX="$HOME/.local"
export EDITOR='code-insiders --wait'
export VISUAL="$EDITOR"
