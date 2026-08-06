#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
test_dir="$(mktemp -d)"
socket="$test_dir/tmux.sock"
session="grid4x3-bell-test"

cleanup() {
    tmux -S "$socket" kill-server >/dev/null 2>&1 || true
    rm -rf -- "$test_dir"
}
trap cleanup EXIT

tmux -S "$socket" -f /dev/null new-session -d -s "$session"
tmux -S "$socket" split-window -t "$session":0
mapfile -t panes < <(
    tmux -S "$socket" list-panes -t "$session":0 -F '#{pane_id}'
)
first="${panes[0]}"
second="${panes[1]}"

TMUX_BIN=tmux "$repo_dir/bin/tmux-pane-bell" \
    mark "$socket" "$first" "done" 0
TMUX_BIN=tmux "$repo_dir/bin/tmux-pane-bell" \
    mark "$socket" "$second" "failed" 0

[[ "$(
    tmux -S "$socket" show-options -pqv -t "$first" @unread_state
)" == "done" ]]
[[ "$(
    tmux -S "$socket" show-options -pqv -t "$second" @unread_state
)" == "failed" ]]
[[ "$(
    tmux -S "$socket" show-options -gqv @unread_done_count
)" == "1" ]]
[[ "$(
    tmux -S "$socket" show-options -gqv @unread_failed_count
)" == "1" ]]

TMUX_BIN=tmux "$repo_dir/bin/tmux-pane-bell" clear "$socket" "$first"
[[ -z "$(
    tmux -S "$socket" show-options -pqv -t "$first" @unread_state
)" ]]

TMUX_BIN=tmux "$repo_dir/bin/tmux-pane-bell" clear-all "$socket"
[[ -z "$(
    tmux -S "$socket" show-options -pqv -t "$second" @unread_state
)" ]]
[[ -z "$(
    tmux -S "$socket" show-options -gqv @unread_done_count
)" ]]
[[ -z "$(
    tmux -S "$socket" show-options -gqv @unread_failed_count
)" ]]

printf 'PASS pane-bell: done failed counts clear clear-all\n'
