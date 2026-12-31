# Read by every zsh, including scripts.
typeset -U path PATH
path=("$HOME/.local/bin" "$HOME/.dotnet" "$HOME/.dotnet/tools" $path)
export DOTNET_ROOT="$HOME/.dotnet"
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
export NPM_CONFIG_PREFIX="$HOME/.local"
export EDITOR='code-insiders --wait'
export VISUAL="$EDITOR"
