#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
bin_dir="$HOME/.local/bin"
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/tmux"

command -v install >/dev/null 2>&1 || {
    echo "grid4x3: the install command is required" >&2
    exit 1
}

install -d -m 0755 "$bin_dir" "$config_dir"
install -m 0755 \
    "$repo_dir/bin/grid4x3" \
    "$repo_dir/bin/grid4x3-agents" \
    "$repo_dir/bin/tmux-pane-label" \
    "$repo_dir/bin/tmux-resurrect-save" \
    "$bin_dir/"
install -m 0644 \
    "$repo_dir/tmux/grid4x3.conf" \
    "$repo_dir/tmux/grid4x3-resurrect.conf" \
    "$config_dir/"

printf '%s\n' \
    "Installed commands in $bin_dir" \
    "Installed tmux fragments in $config_dir" \
    "" \
    "Add this line to ~/.tmux.conf:" \
    "source-file $config_dir/grid4x3.conf" \
    "" \
    "Optional persistence:" \
    "source-file $config_dir/grid4x3-resurrect.conf"
