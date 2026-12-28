#!/usr/bin/env bash
# Install Claude Code, the agent skills and the MCP servers
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
export PATH="$HOME/.local/bin:$PATH"

# Skills and servers that can't be in a public repo; see "Private skills and MCP servers" in the README.
private="${DOTFILES_PRIVATE:-$HOME/dotfiles-private}"

have claude || run_installer "Claude Code" https://claude.ai/install.sh

add_skills() { # <repo or folder> <skill>
  info "Skills from $1"
  run timeout 300 npx -y skills add "$1" --global --yes --skill "$2" \
    --agent claude-code antigravity opencode github-copilot </dev/null >/dev/null \
    || warn "skills from $1 were not installed"
}
if [[ $DRY_RUN == 1 ]] || have npx; then
  while read -r repo skill; do add_skills "$repo" "$skill"; done < <(read_list skills.txt)
  [[ ! -d $private/skills ]] || add_skills "$private/skills" '*'
  if [[ ! -d $HOME/.claude/skills/impeccable ]]; then
    info "Impeccable design skill"
    run timeout 300 npx -y impeccable install --yes --global </dev/null || warn "Impeccable was not installed"
  fi
fi

# Your private servers go first, so a context7 entry with your key wins over the one without.
# Definitions go through stdin to keep the keys out of the process list and the log.
add_servers() { # <file with "mcpServers">
  local name
  while IFS= read -r name; do
    claude mcp get "$name" >/dev/null 2>&1 && continue
    info "MCP server $name"
    [[ $DRY_RUN == 1 ]] || jq -c --arg n "$name" '.mcpServers[$n]' "$1" \
      | claude mcp add-json --scope user "$name" - >/dev/null || warn "the $name MCP server was not added to Claude Code"
  done < <(jq -r '.mcpServers | keys[]' "$1")
}
if [[ $DRY_RUN == 1 ]] || have claude; then
  [[ ! -f $private/claude-mcp.json ]] || add_servers "$private/claude-mcp.json"
  add_servers "$ROOT/lists/claude-mcp.json"
fi

antigravity="$HOME/.gemini/config/mcp_config.json"
if [[ -f $private/antigravity-mcp.json && $DRY_RUN != 1 ]]; then
  info "Private MCP servers for Antigravity"
  mkdir -p "$(dirname "$antigravity")"
  [[ -s $antigravity ]] || echo '{}' >"$antigravity"
  if merged="$(jq -s '.[0] * .[1]' "$antigravity" "$private/antigravity-mcp.json")"; then
    (umask 077; printf '%s\n' "$merged" >"$antigravity.new")
    mv "$antigravity.new" "$antigravity"
  else warn "the private MCP servers were not added to Antigravity"; fi
fi
info "Sign in once to each: claude, Claude, OpenCode, Antigravity and Pen"
