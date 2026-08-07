#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
test_dir="$(mktemp -d)"
test_home="$test_dir/home"
test_config="$test_dir/config"
trap 'rm -rf -- "$test_dir"' EXIT

mkdir -p "$test_home"
HOME="$test_home" XDG_CONFIG_HOME="$test_config" \
    "$repo_dir/install.sh" >/dev/null

for command in \
    grid4x3 \
    grid4x3-audio \
    grid4x3-agents \
    grid4x3-menu \
    grid4x3-personaplex \
    grid4x3-personaplex-server \
    grid4x3-project-border \
    grid4x3-project-menu \
    grid4x3-speech-player \
    grid4x3-speech-server \
    grid4x3-voice \
    grid4x3-voice-server \
    tmux-completion-notify \
    tmux-pane-bell \
    tmux-pane-label \
    tmux-resurrect-save \
    tmux-status-autohide; do
    cmp "$repo_dir/bin/$command" "$test_home/.local/bin/$command"
    [[ -x "$test_home/.local/bin/$command" ]]
done

cmp "$repo_dir/bin/grid4x3-audio.ps1" \
    "$test_home/.local/bin/grid4x3-audio.ps1"
[[ ! -x "$test_home/.local/bin/grid4x3-audio.ps1" ]]
cmp "$repo_dir/bin/grid4x3-speech-player.ps1" \
    "$test_home/.local/bin/grid4x3-speech-player.ps1"
[[ ! -x "$test_home/.local/bin/grid4x3-speech-player.ps1" ]]

cmp \
    "$repo_dir/shell/grid4x3-notify.bash" \
    "$test_config/grid4x3/grid4x3-notify.bash"
[[ ! -x "$test_config/grid4x3/grid4x3-notify.bash" ]]

for config in grid4x3.conf grid4x3-resurrect.conf; do
    cmp "$repo_dir/tmux/$config" "$test_config/tmux/$config"
done

[[ ! -e "$test_home/.tmux.conf" ]]

printf 'PASS install: isolated files match and no user config was edited\n'
