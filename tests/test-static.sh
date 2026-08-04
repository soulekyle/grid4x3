#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

shellcheck \
    "$repo_dir/install.sh" \
    "$repo_dir/bin/grid4x3" \
    "$repo_dir/bin/tmux-resurrect-save" \
    "$repo_dir/tests/test-install.sh" \
    "$repo_dir/tests/test-agents.sh" \
    "$repo_dir/tests/test-layout.sh" \
    "$repo_dir/tests/test-static.sh" \
    "$repo_dir/tests/test-privacy.sh"

python3 - "$repo_dir/bin/tmux-pane-label" <<'PY'
import ast
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
PY

python3 - "$repo_dir/bin/grid4x3-agents" <<'PY'
import ast
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
PY

tmux -f /dev/null -L "grid4x3-config-$$" new-session -d -s config-check
trap 'tmux -L "grid4x3-config-$$" kill-server >/dev/null 2>&1 || true' EXIT
tmux -L "grid4x3-config-$$" source-file "$repo_dir/tmux/grid4x3.conf"

tmux -L "grid4x3-config-$$" list-keys -T prefix A |
    grep -Fq 'grid4x3-agents overview'
tmux -L "grid4x3-config-$$" list-keys -T prefix S |
    grep -Fq 'grid4x3-agents toggle-sidebar'

printf 'PASS static: shellcheck python tmux-config\n'
