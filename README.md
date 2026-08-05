<p align="center">
  <img src="assets/grid4x3.svg" alt="grid4x3: a twelve-pane terminal grid" width="860">
</p>

# grid4x3

A deterministic four-column by three-row tmux workspace.

Run one command to create twelve evenly organized panes in the current
directory. Running it again reuses the same session instead of creating a
duplicate.

```text
┌────────┬────────┬────────┬────────┐
│   1    │   2    │   3    │   4    │
├────────┼────────┼────────┼────────┤
│   5    │   6    │   7    │   8    │
├────────┼────────┼────────┼────────┤
│   9    │   10   │   11   │   12   │
└────────┴────────┴────────┴────────┘
```

## Included

- An exact 4 × 3 layout launcher
- Current-directory inheritance for every pane
- Idempotent session reuse
- Optional initial canvas sizing
- Persistent, user-defined pane labels
- On-demand agent overview and reversible left status sidebar
- Optional tmux-resurrect and tmux-continuum integration
- Isolated install, layout, label, agent, static-analysis, and privacy checks

The repository has no host inventory, project names, terminal output, saved
sessions, shell history, remote-access setup, credentials, analytics, or
telemetry.

## Requirements

- tmux 3.2 or newer
- Bash 4.3 or newer
- Python 3.10 or newer for pane labels and agent views

## Install

```bash
./install.sh
```

Then add the core configuration to `~/.tmux.conf`:

```tmux
source-file ~/.config/tmux/grid4x3.conf
```

Reload tmux:

```bash
tmux source-file ~/.tmux.conf
```

Start the grid from any directory:

```bash
grid4x3
```

The installer copies `grid4x3`, `grid4x3-agents`, `tmux-pane-label`, and
`tmux-resurrect-save` into `~/.local/bin`, plus configuration fragments into
`~/.config/tmux`. It does not edit shell files, edit `~/.tmux.conf`, download
plugins, or send data anywhere.

grid4x3 does not configure terminal-emulator themes, cursors, fonts, window
padding, shell prompts, or Codex preferences. The included tmux fragment
controls only the layout and internal pane borders.

## Shortcuts

After sourcing `grid4x3.conf`, use the normal tmux prefix followed by:

| Key | Action |
| --- | --- |
| `e` | Name or clear the active pane |
| `k` | Clear the active pane label |
| `K` | Clear every label in the current window |
| `A` | Open the metadata-only agent overview |
| `S` | Toggle the left agent-status sidebar |
| Arrow keys | Move between panes |
| `o` | Move to the next pane |

Labels are stored separately from application-controlled pane titles, so a
program cannot accidentally replace them.

The agent overview detects common foreground agent commands from tmux metadata
and labels top-level panes as `OPEN`, `DONE`, or `NEEDS ATTENTION`. It never
reads pane output, process arguments, prompts, or transcripts. When the local
`swarm` skill is installed, the view also shows its privacy-minimal
native-subagent hook state, including role, status, and elapsed time.

The sidebar is off by default. While open it temporarily adds a thirteenth,
full-height pane on the left without taking focus. Press `Prefix` + `S` again
to close it. grid4x3 restores the exact saved layout only when the original
twelve pane IDs still match, so it will not force a stale layout over pane
changes made while the sidebar was open. The sidebar is desktop-only and
refuses to open while the window is zoomed. Select a listed agent key to close
the sidebar, restore the grid, and focus that existing agent pane. Open the
sidebar from the lead Codex pane and press `a` to restore the grid and open
Codex's native `/agent` thread switcher.

## Configuration

The launcher accepts a small set of optional environment variables:

| Variable | Default | Purpose |
| --- | --- | --- |
| `GRID4X3_SOCKET` | tmux default | Use a specific tmux socket |
| `GRID4X3_SESSION` | `grid4x3` | Session name |
| `GRID4X3_ROOT` | current directory | Starting directory for every pane |
| `GRID4X3_START_SIZE` | tmux default | Initial canvas, such as `200x60` |
| `GRID4X3_NO_ATTACH` | `0` | Create or verify the grid without attaching |
| `GRID4X3_SKIP_RESTORE` | `0` | Skip the optional restore wait |
| `GRID4X3_AGENT_PANEL_WIDTH` | `20%` | Agent Deck width; accepts 1%-49% or columns |

Example:

```bash
GRID4X3_SESSION=demo GRID4X3_START_SIZE=200x60 grid4x3
```

Session names may contain letters, numbers, dots, underscores, and hyphens.

## Optional persistence

Persistence requires
[TPM](https://github.com/tmux-plugins/tpm),
[tmux-resurrect](https://github.com/tmux-plugins/tmux-resurrect), and
[tmux-continuum](https://github.com/tmux-plugins/tmux-continuum).
Install TPM explicitly, then add this second line after the core configuration:

```tmux
source-file ~/.config/tmux/grid4x3-resurrect.conf
```

Install the declared plugins with the TPM install binding. The optional
configuration saves layouts and pane labels every 15 minutes and attempts a
restore when tmux starts. Pane-content capture is explicitly disabled because
terminal scrollback can contain sensitive data.

Use `Prefix` + `Ctrl-S` for a manual checkpoint and `Prefix` + `Ctrl-R` to
restore. A checkpoint can restore layout metadata and working directories; it
cannot restore process memory or live connections.

## Test

```bash
./tests/test-static.sh
./tests/test-install.sh
./tests/test-agents.sh
./tests/test-layout.sh
./tests/test-privacy.sh
```

The install test uses a temporary home directory. The agent and layout tests
use disposable tmux sockets and remove them when complete. These tests do not
touch existing user configuration or an existing tmux server.

## Privacy model

The public project contains only reusable implementation. Runtime state remains
local and is excluded from version control. See [docs/PRIVACY.md](docs/PRIVACY.md)
for the boundary and a release checklist.

## License

MIT
