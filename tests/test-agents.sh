#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
test_dir="$(mktemp -d)"
socket="$test_dir/tmux.sock"
session="grid4x3-agent-test"
workspace="$test_dir/workspace"
mission_json="$test_dir/mission.json"
mkdir -p "$workspace"
export GRID4X3_AGENT_LOCK_DIR="$test_dir/locks"

cleanup() {
    tmux -S "$socket" kill-server >/dev/null 2>&1 || true
    rm -rf -- "$test_dir"
}
trap cleanup EXIT

GRID4X3_SOCKET="$socket" \
GRID4X3_SESSION="$session" \
GRID4X3_ROOT="$workspace" \
GRID4X3_START_SIZE=200x60 \
GRID4X3_NO_ATTACH=1 \
GRID4X3_SKIP_RESTORE=1 \
    "$repo_dir/bin/grid4x3"

window_id="$(
    tmux -S "$socket" display-message -p -t "=$session:0" '#{window_id}'
)"
mapfile -t panes < <(
    tmux -S "$socket" list-panes -t "$window_id" -F '#{pane_id}'
)
[[ "${#panes[@]}" == "12" ]]

install -m 0755 /bin/sleep "$test_dir/codex"
install -m 0755 /bin/sleep "$test_dir/claude"
tmux -S "$socket" respawn-pane -k -t "${panes[0]}" \
    "$test_dir/codex 120"
tmux -S "$socket" respawn-pane -k -t "${panes[11]}" \
    "$test_dir/claude 120"
tmux -S "$socket" set-option -pq -t "${panes[0]}" @pane_label alpha
tmux -S "$socket" set-option -pq -t "${panes[11]}" @pane_label omega
tmux -S "$socket" set-option -pq -t "${panes[0]}" @grid4x3_agent 1
tmux -S "$socket" set-option -pq -t "${panes[11]}" @grid4x3_agent 1
tmux -S "$socket" set-option -pq -t "${panes[11]}" @unread_state "done"

printf '%s\n' \
    '[{"session_id":"example-session","label":"fixture mission",' \
    '"status":"active","updated_at":"2026-01-01T00:00:00+00:00",' \
    '"agents":{"agent-running":{"agent_id":"agent-running",' \
    '"role":"explorer","status":"running",' \
    '"started_at":"2026-01-01T00:00:00+00:00"},"agent-done":' \
    '{"agent_id":"agent-done","role":"reviewer","status":"done",' \
    '"started_at":"2026-01-01T00:00:00+00:00",' \
    '"stopped_at":"2026-01-01T00:01:00+00:00"}}}]' \
    >"$mission_json"

snapshot="$(
    GRID4X3_MISSION_JSON="$mission_json" \
    GRID4X3_AGENT_NOW="2026-01-01T00:02:00+00:00" \
        "$repo_dir/bin/grid4x3-agents" snapshot "$socket" "$window_id"
)"
grep -Fq 'alpha' <<<"$snapshot"
grep -Fq 'omega' <<<"$snapshot"
grep -Fq 'OPEN' <<<"$snapshot"
grep -Fq 'DONE' <<<"$snapshot"
grep -Fq 'fixture mission' <<<"$snapshot"
grep -Fq '1 running, 1 done' <<<"$snapshot"
grep -Fq '2m00s' <<<"$snapshot"
grep -Fq '1m00s' <<<"$snapshot"

original_layout="$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{window_layout}'
)"
original_active="$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{pane_id}'
)"
original_panes="$(
    tmux -S "$socket" list-panes -t "$window_id" -F '#{pane_id}' | sort
)"

for _ in 1 2; do
    "$repo_dir/bin/grid4x3-agents" toggle-sidebar "$socket" "$window_id"
    [[ "$(
        tmux -S "$socket" list-panes -t "$window_id" | wc -l
    )" == "13" ]]
    [[ "$(
        tmux -S "$socket" display-message -p -t "$window_id" '#{pane_id}'
    )" == "$original_active" ]]
    [[ "$(
        tmux -S "$socket" list-panes -t "$window_id" \
            -F '#{@grid4x3_agents_sidebar}' | grep -c '^1$'
    )" == "1" ]]
    sidebar_width="$(
        tmux -S "$socket" list-panes -t "$window_id" \
            -F '#{@grid4x3_agents_sidebar} #{pane_width}' |
            awk '$1 == "1" {print $2}'
    )"
    ((sidebar_width >= 38 && sidebar_width <= 41))

    "$repo_dir/bin/grid4x3-agents" toggle-sidebar "$socket" "$window_id"
    [[ "$(
        tmux -S "$socket" list-panes -t "$window_id" | wc -l
    )" == "12" ]]
    [[ "$(
        tmux -S "$socket" display-message -p -t "$window_id" '#{window_layout}'
    )" == "$original_layout" ]]
    [[ "$(
        tmux -S "$socket" display-message -p -t "$window_id" '#{pane_id}'
    )" == "$original_active" ]]
    [[ "$(
        tmux -S "$socket" list-panes -t "$window_id" -F '#{pane_id}' | sort
    )" == "$original_panes" ]]
done

# Concurrent shortcut presses must serialize instead of orphaning pane 13.
set +e
"$repo_dir/bin/grid4x3-agents" toggle-sidebar "$socket" "$window_id" &
first_toggle=$!
"$repo_dir/bin/grid4x3-agents" toggle-sidebar "$socket" "$window_id" &
second_toggle=$!
wait "$first_toggle"
first_status=$?
wait "$second_toggle"
second_status=$?
set -e
[[ "$first_status" == "0" && "$second_status" == "0" ]]
[[ "$(tmux -S "$socket" list-panes -t "$window_id" | wc -l)" == "12" ]]
[[ -z "$(
    tmux -S "$socket" show-options -wqv -t "$window_id" \
        @grid4x3_agents_sidebar_pane
)" ]]

# If the watcher exits unexpectedly, the next toggle must recognize the saved
# pane ID, restore the original layout, and clear stale state.
"$repo_dir/bin/grid4x3-agents" toggle-sidebar "$socket" "$window_id"
sidebar_pane="$(
    tmux -S "$socket" show-options -wqv -t "$window_id" \
        @grid4x3_agents_sidebar_pane
)"
tmux -S "$socket" kill-pane -t "$sidebar_pane"
"$repo_dir/bin/grid4x3-agents" toggle-sidebar "$socket" "$window_id"
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{window_layout}'
)" == "$original_layout" ]]
[[ -z "$(
    tmux -S "$socket" show-options -wqv -t "$window_id" \
        @grid4x3_agents_sidebar_pane
)" ]]

"$repo_dir/bin/grid4x3-agents" toggle-sidebar "$socket" "$window_id"
"$repo_dir/bin/grid4x3-agents" \
    activate-pane "$socket" "$window_id" "${panes[11]}"
[[ "$(tmux -S "$socket" list-panes -t "$window_id" | wc -l)" == "12" ]]
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{pane_id}'
)" == "${panes[11]}" ]]
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{window_layout}'
)" == "$original_layout" ]]
[[ -z "$(
    tmux -S "$socket" show-options -wqv -t "$window_id" \
        @grid4x3_agents_sidebar_pane
)" ]]
tmux -S "$socket" select-pane -t "$original_active"

"$repo_dir/bin/grid4x3-agents" toggle-sidebar "$socket" "$window_id"
"$repo_dir/bin/grid4x3-agents" open-native "$socket" "$window_id"
tmux -S "$socket" capture-pane -p -t "$original_active" |
    grep -Fq '/agent'
[[ "$(tmux -S "$socket" list-panes -t "$window_id" | wc -l)" == "12" ]]
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{pane_id}'
)" == "$original_active" ]]
[[ -z "$(
    tmux -S "$socket" show-options -wqv -t "$window_id" \
        @grid4x3_agents_sidebar_pane
)" ]]

tmux -S "$socket" set-option -wq -t "$window_id" \
    @grid4x3_view_mode phone
if "$repo_dir/bin/grid4x3-agents" \
    toggle-sidebar "$socket" "$window_id" >/dev/null 2>&1; then
    echo "FAIL agents: sidebar opened in phone mode" >&2
    exit 1
fi
tmux -S "$socket" set-option -wuq -t "$window_id" \
    @grid4x3_view_mode

tmux -S "$socket" resize-pane -Z -t "$original_active"
if "$repo_dir/bin/grid4x3-agents" \
    toggle-sidebar "$socket" "$window_id" >/dev/null 2>&1; then
    echo "FAIL agents: sidebar opened while zoomed" >&2
    exit 1
fi
tmux -S "$socket" resize-pane -Z -t "$original_active"
[[ "$(tmux -S "$socket" list-panes -t "$window_id" | wc -l)" == "12" ]]

# Changing the original pane-ID set while the sidebar is open must remove only
# the marked sidebar and refuse to force the stale saved layout.
"$repo_dir/bin/grid4x3-agents" toggle-sidebar "$socket" "$window_id"
tmux -S "$socket" kill-pane -t "${panes[5]}"
if "$repo_dir/bin/grid4x3-agents" \
    toggle-sidebar "$socket" "$window_id" >/dev/null 2>&1; then
    echo "FAIL agents: stale layout was forced after a pane-ID change" >&2
    exit 1
fi
[[ "$(tmux -S "$socket" list-panes -t "$window_id" | wc -l)" == "11" ]]
[[ "$(
    tmux -S "$socket" list-panes -t "$window_id" \
        -F '#{@grid4x3_agents_sidebar}' | grep -c '^1$' || true
)" == "0" ]]

printf 'PASS agents: narrow status, /agent handoff, serialized guarded restore\n'
