# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Overview

This is a personal dotfiles repository that manages configuration files for zsh, git, tmux, neovim, and custom scripts using GNU Stow. The repository uses a git submodule for the neovim configuration (kickstart.nvim).

## Installation and Setup

Run the installation script:
```bash
./install.sh
```

This script:
- Detects OS (macOS via Homebrew or Linux via apt)
- Installs required packages: stow, tmux, neovim, fzf, ripgrep, gnupg, htop, xclip, unzip
- Installs Oh My Zsh
- Installs nvm (Node Version Manager)
- On Linux: builds and installs tmux-mem-cpu-load from source
- On Linux: installs Keybase
- Imports GPG keys from Keybase
- Uses stow to symlink all dotfiles to home directory

### Manual Post-Installation Steps

After running install.sh, you must:
1. Install a Nerd Font manually (copy to `~/Library/Fonts` on macOS or `~/.local/share/fonts` on Linux)
2. Configure terminal to use the Nerd Font
3. Trust the GPG key:
   ```bash
   gpg --edit-key 613BED3B035FB1AD0CB1A1063C50DE7686FB9E60
   gpg> fpr
   gpg> trust
   # Choose 5 = I trust ultimately
   gpg> save
   ```

## Repository Structure

The repository uses GNU Stow's directory structure where each top-level directory represents a package to be stowed:

- `zsh/` - Contains `.zshrc` and `.zsh_profile`
- `git/.config/git/` - Contains git `config` and `ignore` files
- `tmux/.config/tmux/` - Contains `tmux.conf`
- `nvim/.config/nvim/` - Git submodule pointing to kickstart.nvim fork
- `bin/.local/bin/` - Custom executable scripts
- `claude/.claude/` - Claude Code `statusline-command.sh` (context tokens vs autocompact limit, prompt cache TTL and warm/cold time left, session cache hit rate). `settings.json` is not tracked; it needs `"statusLine": {"type": "command", "command": "bash ~/.claude/statusline-command.sh", "refreshInterval": 60}`

## Stow Management

To add/update dotfiles:
```bash
# Stow a specific package
stow zsh

# Restow all packages
for dir in */; do [ -d "$dir" ] && stow -v "$dir"; done

# Remove a stowed package
stow -D zsh
```

## Git Submodule Management

The neovim configuration is managed as a submodule (kickstart.nvim fork).

Update submodule to latest commit:
```bash
git submodule update --remote
```

## Custom Scripts in bin/.local/bin/

- `tmux-sessionizer` - Fuzzy finder for creating/switching tmux sessions from directories (bound to `<prefix>f` in tmux)
- `gcmgen` - AI-powered commit message generator using Cody CLI; extracts ticket numbers from branch names and generates 5 commit message options
- `contributizer` - Python tool that uses git blame to generate a tree view of code contributions by author per file/directory
- `copy` - Cross-platform clipboard utility that works with xclip/xsel (Linux) or pbcopy (macOS)
- `rsc` - Rsync wrapper for syncing files to/from Indeed CVM (use `-r` flag for reverse sync); respects gitignore; set `RSC_HOST` environment variable to override default host
- `get-openai-api-key` - Retrieves OpenAI API key
- `ldappass` - Retrieves LDAP password
- `git-branch-review` - Bound to `<prefix>G` (side pane): `git fetch origin`, `git reset --soft $(git merge-base origin/HEAD HEAD)`, then `nvim +Git` so the whole branch shows as staged; restores the original HEAD on exit unless HEAD moved during the review
- `claude-threads` - Python CLI for the Claude thread registry (`~/.local/state/claude-threads/threads/<session_id>.json`): pin, snooze, settle, open/resume, sweep, the `<prefix>i` inbox (inbox / pinned / snoozed / settled views), and snapshot/restore (`<prefix>R`). A snooze of `SNOOZE_CLOSE_HOURS` (default 8, 0 = off) or more closes the window once Claude is idle (right away, or via `close-snoozed` from the hook when the turn ends) and the timer wake resumes it in a new window; opening the thread during the snooze cancels the close. In the inbox ctrl-s settles and closes the window like `<prefix>S` (or unsettles a settled thread); ctrl-x runs `delete` (two confirmations), in the settled view only. `delete` and `prune` remove a thread permanently, including its transcript; otherwise the sweep would backfill it again. The sweep auto-prunes closed threads that are empty (no prompt ever sent, e.g. an untouched `/clear`) or unresumable (transcript deleted, e.g. with a removed worktree; `PRUNE_EMPTY_HOURS`, default 1, 0 = off). The preview shows prompt-cache state (warm with time left, or cold and how many context tokens the next prompt re-writes) from the transcript's last API call, plus total tokens / cache-read share from `ccusage session --json`, cached in `$STATE/ccusage-sessions.json` by `usage-refresh` (opening the inbox runs it in the background when older than 10 min). All registry writes go through its `update_thread()` (mkdir lock + tmp/rename); the `claude-tmux-state` hook takes the same lock
- `claude-tmux-state` - Claude Code hook for every event: records the session in the registry and mirrors running/approval/done/failed state into tmux window options. Runs on every tool call, so keep it fast
- `claude-threads-tick` - Called from the tmux status bar every 1s (`status-interval 1`, so running windows pulse ●/○); wakes expired snoozes and, once a minute in the background, runs `claude-threads snapshot` (tmux windows + Claude launch flags, used by `claude-threads restore` / `<prefix>R`). No forks on the fast path
- `claude-tmux-speak` - Speech wrapper for Claude alerts: macOS `say`, else `spd-say` (speech-dispatcher) on Linux (`CLAUDE_TMUX_SPEAK=0` mutes, `CLAUDE_TMUX_SPEAK_VOLUME` sets loudness)

## Configuration Details

### Git Configuration
- Commits are GPG-signed by default
- Editor is nvim
- Auto-correct is enabled with 20 decisecond delay
- Excludes file: `~/.config/git/ignore`

### Tmux Configuration
- Prefix key: default (Ctrl-b)
- Custom keybindings:
  - `<prefix>r` - Reload tmux config
  - `<prefix>Tab` - Switch to last session
  - `<prefix>j/k` - Switch to next/previous session
  - `<prefix>f` - Open tmux-sessionizer popup
- Status bar at top with system stats (uptime, CPU/memory via tmux-mem-cpu-load)
- Mouse mode enabled
- Windows and panes numbered starting from 1

### Zsh Configuration
- Uses Oh My Zsh with "robbyrussell" theme
- Loads nvm (Node Version Manager)
- Includes terraform bash completion
- Alias: `opengit` - Opens current git remote in Chrome
- Alias: `claude5m` - Starts Claude Code with the 5-minute prompt cache TTL (the user settings default to 1h)
- Sources `.zsh_profile` which adds `~/.local/bin` and `/opt/nvim-linux-x86_64/bin` to PATH
- Sets `GPG_TTY=$(tty)` for GPG signing

## Memories
- Always use descriptive variable names
