#!/usr/bin/env bash
# Install Claude Code, Codex and the agent skills
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
export PATH="$HOME/.local/bin:$PATH"

have claude || run_installer "Claude Code" https://claude.ai/install.sh
have codex || run_installer "Codex" https://chatgpt.com/codex/install.sh CODEX_NON_INTERACTIVE=true

if [[ $DRY_RUN == 1 ]] || have npx; then
  while read -r repo skill; do
    info "Skills from $repo"
    run timeout 300 npx -y skills add "$repo" --global --yes --agent claude-code codex --skill "$skill" </dev/null >/dev/null \
      || warn "skills from $repo were not installed"
  done < <(read_list skills.txt)
  if [[ ! -d $HOME/.claude/skills/impeccable ]]; then
    info "Impeccable design skill"
    run timeout 300 npx -y impeccable install --yes --global </dev/null || warn "Impeccable was not installed"
  fi
fi

if [[ $DRY_RUN != 1 ]] && have claude && ! claude mcp get context7 >/dev/null 2>&1; then
  claude mcp add --scope user --transport http context7 https://mcp.context7.com/mcp >/dev/null \
    || warn "the Context7 MCP server was not added"
fi
info "Sign in once to each: claude, codex, Claude, OpenCode, Antigravity and Pen"
