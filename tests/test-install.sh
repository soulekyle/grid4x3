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

for command in grid4x3 grid4x3-agents tmux-pane-label tmux-resurrect-save; do
    cmp "$repo_dir/bin/$command" "$test_home/.local/bin/$command"
    [[ -x "$test_home/.local/bin/$command" ]]
done

for config in grid4x3.conf grid4x3-resurrect.conf; do
    cmp "$repo_dir/tmux/$config" "$test_config/tmux/$config"
done

[[ ! -e "$test_home/.tmux.conf" ]]

printf 'PASS install: isolated files match and no user config was edited\n'
