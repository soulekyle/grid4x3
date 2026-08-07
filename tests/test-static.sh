#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

shellcheck \
    "$repo_dir/install.sh" \
    "$repo_dir/bin/grid4x3" \
    "$repo_dir/bin/grid4x3-menu" \
    "$repo_dir/bin/grid4x3-project-menu" \
    "$repo_dir/tests/test-voice.sh" \
    "$repo_dir/tests/test-audio.sh" \
    "$repo_dir/bin/tmux-resurrect-save" \
    "$repo_dir/bin/tmux-status-autohide" \
    "$repo_dir/shell/grid4x3-notify.bash" \
    "$repo_dir/tests/test-install.sh" \
    "$repo_dir/tests/test-agents.sh" \
    "$repo_dir/tests/test-pane-bell.sh" \
    "$repo_dir/tests/test-layout.sh" \
    "$repo_dir/tests/test-static.sh" \
    "$repo_dir/tests/test-privacy.sh"

python3 - \
    "$repo_dir/bin/tmux-pane-label" \
    "$repo_dir/bin/grid4x3-audio" \
    "$repo_dir/bin/grid4x3-personaplex" \
    "$repo_dir/bin/grid4x3-personaplex-server" \
    "$repo_dir/bin/grid4x3-speech-player" \
    "$repo_dir/bin/grid4x3-speech-server" \
    "$repo_dir/bin/grid4x3-voice" \
    "$repo_dir/bin/grid4x3-voice-server" <<'PY'
import ast
import pathlib
import sys

for argument in sys.argv[1:]:
    path = pathlib.Path(argument)
    ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
PY

python3 - "$repo_dir/bin/grid4x3-agents" <<'PY'
import ast
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
PY

python3 - \
    "$repo_dir/bin/grid4x3-project-border" \
    "$repo_dir/bin/tmux-completion-notify" \
    "$repo_dir/tests/test-completion-notify.py" <<'PY'
import ast
import pathlib
import sys

for argument in sys.argv[1:]:
    path = pathlib.Path(argument)
    ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
PY

perl -c "$repo_dir/bin/tmux-pane-bell" >/dev/null

tmux -f /dev/null -L "grid4x3-config-$$" new-session -d -s config-check
trap 'tmux -L "grid4x3-config-$$" kill-server >/dev/null 2>&1 || true' EXIT
tmux -L "grid4x3-config-$$" set-option -g @grid4x3-bin "$repo_dir/bin"
tmux -L "grid4x3-config-$$" source-file "$repo_dir/tmux/grid4x3.conf"

if tmux -L "grid4x3-config-$$" show-options -gv pane-border-format |
    grep -Fq '@grid4x3_slot'; then
    echo "FAIL static: hidden voice slot leaked into pane border" >&2
    exit 1
fi

tmux -L "grid4x3-config-$$" list-keys -T prefix A |
    grep -Fq 'grid4x3-agents overview'
tmux -L "grid4x3-config-$$" list-keys -T prefix S |
    grep -Fq 'grid4x3-agents toggle-sidebar'
voice_binding="$(tmux -L "grid4x3-config-$$" list-keys -T prefix V)"
grep -Fq 'grid4x3-voice wake-toggle' <<<"$voice_binding"
grep -Fq '#{socket_path}' <<<"$voice_binding"
grep -Fq '#{window_id}' <<<"$voice_binding"
grep -Fq 'run-shell -b' <<<"$voice_binding"
if grep -Fq 'display-popup' <<<"$voice_binding"; then
    echo "FAIL static: Jarvis binding opens a popup" >&2
    exit 1
fi
if grep -Eq "\\\$HOME|#\\{HOME\\}|~/" <<<"$voice_binding"; then
    echo "FAIL static: Jarvis binding retained an unresolved home path" >&2
    exit 1
fi
tmux -L "grid4x3-config-$$" list-keys -T prefix X |
    grep -Fq 'grid4x3-voice speech-stop'
audio_binding="$(tmux -L "grid4x3-config-$$" list-keys -T prefix M)"
grep -Fq "$HOME/.local/bin/grid4x3-audio menu" <<<"$audio_binding"
if grep -Fq -- '-c "#{client_tty}"' <<<"$audio_binding"; then
    echo "FAIL static: audio popup retained an unexpanded client target" >&2
    exit 1
fi
tmux -L "grid4x3-config-$$" list-keys -T prefix h |
    grep -Fq 'grid4x3-menu'
tmux -L "grid4x3-config-$$" list-keys -T prefix C-b |
    grep -Fq 'grid4x3-project-menu'
tmux -L "grid4x3-config-$$" list-keys -T prefix u |
    grep -Fq 'tmux-pane-bell next'
[[ "$(
    tmux -L "grid4x3-config-$$" show-options -qv -t config-check status
)" == "off" ]]

socket_path="$(
    tmux -L "grid4x3-config-$$" display-message -p '#{socket_path}'
)"
window_id="$(
    tmux -L "grid4x3-config-$$" display-message -p '#{window_id}'
)"
pane_id="$(
    tmux -L "grid4x3-config-$$" display-message -p '#{pane_id}'
)"
GRID4X3_MENU_DRY_RUN=1 \
    "$repo_dir/bin/grid4x3-menu" \
    /dev/ttys999 \
    "$socket_path" \
    "$window_id" \
    "$pane_id" |
    grep -Fq 'grid4x3-project-menu'
GRID4X3_MENU_DRY_RUN=1 \
    "$repo_dir/bin/grid4x3-menu" \
    /dev/ttys999 \
    "$socket_path" \
    "$window_id" \
    "$pane_id" |
    grep -Fq 'grid4x3-voice'
GRID4X3_MENU_DRY_RUN=1 \
    "$repo_dir/bin/grid4x3-menu" \
    /dev/ttys999 \
    "$socket_path" \
    "$window_id" \
    "$pane_id" |
    grep -Fq 'grid4x3-audio'
GRID4X3_MENU_DRY_RUN=1 \
    "$repo_dir/bin/grid4x3-project-menu" \
    /dev/ttys999 \
    "$socket_path" \
    "$pane_id" |
    grep -Fq 'colour33'

tmux -L "grid4x3-config-$$" set-option -g status on
"$repo_dir/bin/tmux-status-autohide" "$socket_path" config-check
[[ "$(
    tmux -L "grid4x3-config-$$" show-options -qv -t config-check status
)" == "off" ]]

printf 'PASS static: shellcheck python perl tmux-config\n'
