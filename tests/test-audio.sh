#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
test_dir="$(mktemp -d)"
state="$test_dir/audio.json"
trap 'rm -rf -- "$test_dir"' EXIT

input_one='{0.0.1.00000000}.{11111111-1111-1111-1111-111111111111}'
input_two='{0.0.1.00000000}.{22222222-2222-2222-2222-222222222222}'
output_one='{0.0.0.00000000}.{33333333-3333-3333-3333-333333333333}'
output_two='{0.0.0.00000000}.{44444444-4444-4444-4444-444444444444}'

sed \
    -e "s|INPUT_ONE|$input_one|g" \
    -e "s|INPUT_TWO|$input_two|g" \
    -e "s|OUTPUT_ONE|$output_one|g" \
    -e "s|OUTPUT_TWO|$output_two|g" \
    >"$state" <<'JSON'
{
  "endpoints": [
    {"id": "INPUT_ONE", "kind": "input", "name": "Desk microphone", "status": "OK"},
    {"id": "INPUT_TWO", "kind": "input", "name": "Headset microphone", "status": "OK"},
    {"id": "OUTPUT_ONE", "kind": "output", "name": "Desk speakers", "status": "OK"},
    {"id": "OUTPUT_TWO", "kind": "output", "name": "Headphones", "status": "OK"}
  ],
  "defaults": {
    "input": {"console": "INPUT_ONE", "multimedia": "INPUT_ONE", "communications": "INPUT_ONE"},
    "output": {"console": "OUTPUT_ONE", "multimedia": "OUTPUT_ONE", "communications": "OUTPUT_ONE"}
  }
}
JSON

GRID4X3_AUDIO_TEST_STATE="$state" \
    "$repo_dir/bin/grid4x3-audio" list |
    python3 -c 'import json, sys; data=json.load(sys.stdin); assert len(data["endpoints"]) == 4'

GRID4X3_AUDIO_TEST_STATE="$state" \
    "$repo_dir/bin/grid4x3-audio" set input "$input_two" --dry-run \
    >/dev/null
grep -Fq "$input_one" "$state"

GRID4X3_AUDIO_TEST_STATE="$state" \
    "$repo_dir/bin/grid4x3-audio" set input "$input_two" >/dev/null
python3 - "$state" "$input_two" <<'PY'
import json
import pathlib
import sys

state = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
assert set(state["defaults"]["input"].values()) == {sys.argv[2]}
PY

if GRID4X3_AUDIO_TEST_STATE="$state" \
    "$repo_dir/bin/grid4x3-audio" set input "$output_two" >/dev/null 2>&1; then
    echo "FAIL audio: output endpoint was accepted as an input" >&2
    exit 1
fi

printf 'PASS audio: endpoint validation dry-run and role synchronization\n'
