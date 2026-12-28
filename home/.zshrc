# History
HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=50000
setopt share_history hist_ignore_all_dups hist_ignore_space hist_reduce_blanks

# Behaviour
setopt auto_cd interactive_comments no_beep
bindkey -e
bindkey '^[[1;5C' forward-word         # Ctrl+Right
bindkey '^[[1;5D' backward-word        # Ctrl+Left
bindkey '^[[3~' delete-char            # Delete
bindkey '^[[H' beginning-of-line       # Home
bindkey '^[[F' end-of-line             # End

# Up and Down search history for what is already typed
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search

# Completion: menu selection, case-insensitive
autoload -Uz compinit
mkdir -p "$HOME/.cache/zsh"
compinit -d "$HOME/.cache/zsh/zcompdump"
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'

# Aliases
if (( $+commands[eza] )); then
  alias ls='eza --group-directories-first --icons=auto'
  alias ll='ls -l --git'
  alias la='ls -la --git'
  alias lt='ls --tree --level=2'
fi
export BAT_THEME='Catppuccin Latte'
alias g='git' gs='git status -sb' gd='git diff' gl='git log --oneline --graph -20'
alias dc='docker compose'
alias code='code-insiders'

# fzf: Ctrl+R history, Ctrl+T files, Alt+C folders
if (( $+commands[fzf] )); then
  source <(fzf --zsh)
  (( $+commands[fd] )) && export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
  export FZF_CTRL_T_COMMAND="${FZF_DEFAULT_COMMAND:-}"
  export FZF_DEFAULT_OPTS='--height=40% --layout=reverse --border
    --color=bg+:#ccd0da,spinner:#dc8a78,hl:#d20f39,fg:#4c4f69,header:#d20f39,info:#8839ef
    --color=pointer:#dc8a78,marker:#7287fd,fg+:#4c4f69,prompt:#8839ef,hl+:#d20f39'
fi

# Machine-only settings that should not be in a public repo
[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local

(( $+commands[starship] )) && eval "$(starship init zsh)"

# Keep these last; syntax highlighting has to wrap everything above.
[[ -r /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]] && source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
[[ -r /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] && source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
true
