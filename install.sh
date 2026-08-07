#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
bin_dir="$HOME/.local/bin"
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/tmux"
shell_dir="${XDG_CONFIG_HOME:-$HOME/.config}/grid4x3"

command -v install >/dev/null 2>&1 || {
    echo "grid4x3: the install command is required" >&2
    exit 1
}

install -d -m 0755 "$bin_dir" "$config_dir" "$shell_dir"
install -m 0755 \
    "$repo_dir/bin/grid4x3" \
    "$repo_dir/bin/grid4x3-audio" \
    "$repo_dir/bin/grid4x3-agents" \
    "$repo_dir/bin/grid4x3-menu" \
    "$repo_dir/bin/grid4x3-personaplex" \
    "$repo_dir/bin/grid4x3-personaplex-server" \
    "$repo_dir/bin/grid4x3-project-border" \
    "$repo_dir/bin/grid4x3-project-menu" \
    "$repo_dir/bin/grid4x3-speech-player" \
    "$repo_dir/bin/grid4x3-speech-server" \
    "$repo_dir/bin/grid4x3-voice" \
    "$repo_dir/bin/grid4x3-voice-server" \
    "$repo_dir/bin/tmux-completion-notify" \
    "$repo_dir/bin/tmux-pane-bell" \
    "$repo_dir/bin/tmux-pane-label" \
    "$repo_dir/bin/tmux-resurrect-save" \
    "$repo_dir/bin/tmux-status-autohide" \
    "$bin_dir/"
install -m 0644 \
    "$repo_dir/bin/grid4x3-audio.ps1" \
    "$repo_dir/bin/grid4x3-speech-player.ps1" \
    "$bin_dir/"
install -m 0644 \
    "$repo_dir/tmux/grid4x3.conf" \
    "$repo_dir/tmux/grid4x3-resurrect.conf" \
    "$config_dir/"
install -m 0644 \
    "$repo_dir/shell/grid4x3-notify.bash" \
    "$shell_dir/"

printf '%s\n' \
    "Installed commands in $bin_dir" \
    "Installed tmux fragments in $config_dir" \
    "" \
    "Add this line to ~/.tmux.conf:" \
    "source-file $config_dir/grid4x3.conf" \
    "" \
    "Optional persistence:" \
    "source-file $config_dir/grid4x3-resurrect.conf" \
    "" \
    "Optional interactive-command completion markers:" \
    "source $shell_dir/grid4x3-notify.bash"
