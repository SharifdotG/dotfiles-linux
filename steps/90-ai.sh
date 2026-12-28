#!/usr/bin/env bash
# Install Claude Code, the agent skills and the Context7 MCP server
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
export PATH="$HOME/.local/bin:$PATH"

have claude || run_installer "Claude Code" https://claude.ai/install.sh

if [[ $DRY_RUN == 1 ]] || have npx; then
  while read -r repo skill; do
    info "Skills from $repo"
    run timeout 300 npx -y skills add "$repo" --global --yes --skill "$skill" \
      --agent claude-code antigravity opencode github-copilot </dev/null >/dev/null \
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
info "Sign in once to each: claude, Claude, OpenCode, Antigravity and Pen"
info "MCP servers that need your own key are listed in the README"
