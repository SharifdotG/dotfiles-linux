# dotfiles-linux

Ubuntu 26.10 for one machine, my personal ThinkPad T490s: no snap, no telemetry, my apps, my settings. The installer checks the model and refuses to run on any other PC.

| Hardware | How it is set up |
| --- | --- |
| Intel Core i5-8365U, 16 GB RAM | Ubuntu's thermald and power profiles |
| Intel UHD Graphics 620 | Intel's media driver, for hardware video decoding |
| 1920x1080 display | GNOME 51 has fractional scaling built in; pick 125% in Settings > Displays |
| Synaptics fingerprint reader (06cb:00bd) | Login and sudo by fingerprint |
| 256 GB SSD | Docker's build cache capped at 4 GB, logs at 30 MB per container |
| Battery | Charging stops near 80% |

Still on Windows? Read [docs/before-you-wipe.md](docs/before-you-wipe.md) first.

## Install

On the new system, open the terminal from inside the desktop and run:

```bash
sudo apt update && sudo apt install -y git
git clone https://github.com/SharifdotG/dotfiles-linux.git ~/dotfiles-linux
cd ~/dotfiles-linux
./install.sh --dry-run   # look first
./install.sh
```

Restart when it finishes. Keep the folder where it is, because your config files link to it.

Every step can be run again safely, alone or together:

```bash
./install.sh debloat
./install.sh link desktop
```

| Step | What it does |
| --- | --- |
| `debloat` | Deletes every snap and snapd, blocks them from coming back, purges telemetry, crash reporting and unused apps, silences Ubuntu Pro |
| `repos` | Adds the official apt repos for Docker, Firefox, GitHub CLI, Node 24 and Claude |
| `packages` | Upgrades the system and installs [lists/apt.txt](lists/apt.txt) |
| `apps` | Chrome, VS Code Insiders, Zed Preview, Vesktop, OpenCode, Antigravity, Pen, Telegram (Flathub) and fonts |
| `dev` | Docker without sudo, PostgreSQL 18 on port 5434, pnpm and Shopify CLI, Python 3.14 through uv |
| `link` | Links the config files, asks for your git name and email, makes zsh the default shell, installs VS Code extensions |
| `desktop` | Light theme, blue accent, dock favourites, Ptyxis in Catppuccin Latte |
| `laptop` | Firmware check, fingerprint login, 80% battery charge limit |
| `ai` | Claude Code, [agent skills](lists/skills.txt) and MCP servers for Claude Code, plus your private ones |

## Change things

| To change | Edit |
| --- | --- |
| Which packages are removed or installed | the files in [lists/](lists) |
| Shell, prompt, git, VS Code and Zed settings | the files in [home/](home), linked into your home folder |
| GNOME and terminal settings | [lists/gsettings.txt](lists/gsettings.txt), then `./install.sh desktop` |
| Claude Code settings and Antigravity MCP servers | [seed/](seed), copied once and never overwritten |

A file that was already in your home folder is moved to `~/.local/state/dotfiles/backup-<date>`, never deleted.

Settings that let coding agents run without asking (VS Code, Claude Code, Zed) are left out on purpose; turn them on by hand if you want them. My own [Catppuccin Dark Pro](https://github.com/SharifdotG/Catppuccin-Dark-Pro) theme isn't on the VS Code marketplace, so it is installed by hand too.

This repo is public. Keep secrets and machine-only settings in `~/.zshrc.local` and `~/.gitconfig`.

## C and C++

GCC, gdb and clangd are installed for competitive programming. `cprun` compiles one file and runs it, with C++17 and all the useful warnings on:

```bash
cprun a.cpp                      # type the input yourself
cprun a.cpp < in.txt             # read it from a file
cprun -d a.cpp < in.txt          # debug build: finds out-of-range access and overflow
CPP_STD=c++20 cprun a.cpp        # another C++ version
```

The Run button in VS Code (Ctrl+Alt+N) uses it too. It prints the run time, allows deep recursion like most judges, and keeps the built programs in `~/.cache/cprun` instead of next to your code.

## Private skills and MCP servers

MCP servers that need no key are in the repo: [Claude Code](lists/claude-mcp.json), [VS Code](home/.config/Code%20-%20Insiders/User/mcp.json) and [Antigravity](seed/.gemini/config/mcp_config.json). VS Code asks for the Context7 and Tavily keys the first time. Pen registers its own server when it starts.

Anything with a key, and skills that aren't published anywhere, go in `~/dotfiles-private`, which never touches this repo:

| In `~/dotfiles-private` | What the `ai` step does with it |
| --- | --- |
| `skills/<name>/SKILL.md` | Installs each skill for Claude Code, Antigravity, OpenCode and Copilot |
| `claude-mcp.json` | Adds the servers in `{"mcpServers": {...}}` to Claude Code |
| `antigravity-mcp.json` | Merges the same kind of list into Antigravity |

Put the folder in place, then run `./install.sh ai`.

## Keep it up to date

`update-all` updates apt, the vendor debs, Flatpak, npm tools, Python tools and agent skills. Pen is a large download, so update it separately with `UPDATE_PEN=1 ./install.sh apps`.

Ubuntu 26.10 is supported until July 2027, so plan on moving to 27.04 when it is out. After a release upgrade run `./install.sh debloat repos`, since the upgrade can bring packages back and switches off outside repos.

## Why some things stay

`ubuntu-pro-client`, `whoopsie-preferences` and `libwhoopsie0` look like bloat, but on 26.10 removing any of them removes GNOME as well. The first is silenced; the other two do nothing once `whoopsie` is gone. The debloat step simulates every removal and stops if it would touch the desktop, network or boot packages.

## Test

`./tests/run.sh` checks the scripts and configs without changing anything.
