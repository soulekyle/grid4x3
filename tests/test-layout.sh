#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
test_dir="$(mktemp -d)"
socket="$test_dir/tmux.sock"
session="grid4x3-test"
workspace="$test_dir/workspace"
state_file="$test_dir/state/snapshot"
mkdir -p "$workspace"

cleanup() {
    tmux -S "$socket" kill-server >/dev/null 2>&1 || true
    rm -rf -- "$test_dir"
}
trap cleanup EXIT

run_grid() {
    GRID4X3_SOCKET="$socket" \
    GRID4X3_SESSION="$session" \
    GRID4X3_ROOT="$workspace" \
    GRID4X3_START_SIZE=200x60 \
    GRID4X3_NO_ATTACH=1 \
    GRID4X3_SKIP_RESTORE=1 \
        "$repo_dir/bin/grid4x3"
}

run_grid

target="=$session:0"
pane_count="$(tmux -S "$socket" list-panes -t "$target" | wc -l)"
column_count="$(
    tmux -S "$socket" list-panes -t "$target" -F '#{pane_left}' |
        sort -nu |
        wc -l
)"
row_count="$(
    tmux -S "$socket" list-panes -t "$target" -F '#{pane_top}' |
        sort -nu |
        wc -l
)"

[[ "$pane_count" == "12" ]]
[[ "$column_count" == "4" ]]
[[ "$row_count" == "3" ]]

expected_slot=1
while IFS=$'\t' read -r _top _left slot; do
    [[ "$slot" == "$expected_slot" ]]
    expected_slot=$((expected_slot + 1))
done < <(
    tmux -S "$socket" list-panes -t "$target" \
        -F $'#{pane_top}\t#{pane_left}\t#{@grid4x3_slot}' |
        sort -n -k1,1 -k2,2
)
[[ "$expected_slot" == "13" ]]

while IFS= read -r pane_path; do
    [[ "$pane_path" == "$workspace" ]]
done < <(tmux -S "$socket" list-panes -t "$target" -F '#{pane_current_path}')

# Re-running the launcher must reuse the session without adding panes.
run_grid
[[ "$(tmux -S "$socket" list-panes -t "$target" | wc -l)" == "12" ]]

tmux -S "$socket" source-file "$repo_dir/tmux/grid4x3.conf"
pane_id="$(tmux -S "$socket" list-panes -t "$target" -F '#{pane_id}' | head -n 1)"

"$repo_dir/bin/tmux-pane-label" set "$socket" "$pane_id" "example"
[[ "$(
    tmux -S "$socket" show-options -pqv -t "$pane_id" @pane_label
)" == "example" ]]

TMUX_BIN=tmux \
    "$repo_dir/bin/grid4x3-project-border" \
    pane \
    "$socket" \
    "$pane_id" \
    colour33
[[ "$(
    tmux -S "$socket" show-options -pqv -t "$pane_id" \
        @project_border_colour
)" == "colour33" ]]

TMUX="$socket,0,0" "$repo_dir/bin/tmux-pane-label" save "$state_file"
[[ "$(python3 -c 'import os, sys; print(oct(os.stat(sys.argv[1]).st_mode & 0o777)[2:])' "$test_dir/state")" == "700" ]]
[[ "$(python3 -c 'import os, sys; print(oct(os.stat(sys.argv[1]).st_mode & 0o777)[2:])' "$state_file")" == "600" ]]

"$repo_dir/bin/tmux-pane-label" clear "$socket" "$pane_id"
tmux -S "$socket" set-option -pu -t "$pane_id" @grid4x3_slot
TMUX_BIN=tmux \
    "$repo_dir/bin/grid4x3-project-border" \
    pane \
    "$socket" \
    "$pane_id" \
    clear
[[ -z "$(
    tmux -S "$socket" show-options -pqv -t "$pane_id" @pane_label
)" ]]
[[ -z "$(
    tmux -S "$socket" show-options -pqv -t "$pane_id" @grid4x3_slot
)" ]]
[[ -z "$(
    tmux -S "$socket" show-options -pqv -t "$pane_id" \
        @project_border_colour
)" ]]

TMUX="$socket,0,0" "$repo_dir/bin/tmux-pane-label" restore "$state_file"
[[ "$(
    tmux -S "$socket" show-options -pqv -t "$pane_id" @pane_label
)" == "example" ]]
[[ "$(
    tmux -S "$socket" show-options -pqv -t "$pane_id" \
        @project_border_colour
)" == "colour33" ]]
[[ "$(
    tmux -S "$socket" show-options -pqv -t "$pane_id" @grid4x3_slot
)" == "1" ]]

printf 'PASS layout: panes=12 columns=4 rows=3 labels-borders-slots=restored\n'
