#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
test_dir="$(mktemp -d)"
socket="$test_dir/tmux.sock"
session="grid4x3-voice-test"
workspace="$test_dir/workspace"
marker_one="$workspace/x"
marker_two="$workspace/y"
mkdir -p "$workspace"

cleanup() {
    if [[ -n "${server_pid:-}" ]]; then
        kill "$server_pid" >/dev/null 2>&1 || true
        wait "$server_pid" >/dev/null 2>&1 || true
    fi
    if [[ -n "${speech_server_pid:-}" ]]; then
        kill "$speech_server_pid" >/dev/null 2>&1 || true
        wait "$speech_server_pid" >/dev/null 2>&1 || true
    fi
    tmux -S "$socket" kill-server >/dev/null 2>&1 || true
    rm -rf -- "$test_dir"
}
trap cleanup EXIT

# Keep a seed session alive while the grid is created so pane IDs no longer
# equal pane indexes. tmux layout leaves contain numeric pane IDs.
tmux -S "$socket" new-session -d -s voice-id-seed -x 200 -y 60 -c "$workspace"
for _ in {1..4}; do
    tmux -S "$socket" split-window -h -t voice-id-seed:0 -c "$workspace"
done

GRID4X3_SOCKET="$socket" \
GRID4X3_SESSION="$session" \
GRID4X3_ROOT="$workspace" \
GRID4X3_START_SIZE=200x60 \
GRID4X3_NO_ATTACH=1 \
GRID4X3_SKIP_RESTORE=1 \
GRID4X3_VOICE_AUTOSTART=0 \
    "$repo_dir/bin/grid4x3"
tmux -S "$socket" kill-session -t voice-id-seed

window_id="$(
    tmux -S "$socket" display-message -p -t "=$session:0" '#{window_id}'
)"

[[ "$(
    "$repo_dir/bin/grid4x3-voice" parse \
        'terminal eleven, review the authentication tests'
)" == $'11\treview the authentication tests' ]]
[[ "$(
    "$repo_dir/bin/grid4x3-voice" parse 'Pane number 4: summarize this'
)" == $'4\tsummarize this' ]]
[[ "$(
    "$repo_dir/bin/grid4x3-voice" parse \
        'Terminal Release Review, summarize the current diff'
)" == $'release review\tsummarize the current diff' ]]
if "$repo_dir/bin/grid4x3-voice" parse \
    'terminal thirteen, do not route this' >/dev/null 2>&1; then
    echo "FAIL voice: out-of-range terminal was accepted" >&2
    exit 1
fi

# Isolated noise must not satisfy the sustained-speech gate used by one-shot
# microphone diagnostics.
python3 - "$repo_dir/bin/grid4x3-voice" <<'PY'
import runpy
import sys

voice = runpy.run_path(sys.argv[1])
should_start = voice["should_start_speech"]

assert not should_start(0.2, [True] * 20, 0.6, 9)
assert not should_start(0.8, [True] * 4 + [False] * 16, 0.6, 9)
assert should_start(0.8, [False] * 8 + [True] * 12, 0.6, 9)

sanitize = voice["sanitize_speech_text"]
assert sanitize("  The tests passed.\n") == "The tests passed."
for unsafe in (
    "See https://example.com",
    "Changed /" "home/person/private.txt",
    "token=very-secret-value",
    "Run `git status`",
):
    try:
        sanitize(unsafe)
    except voice["VoiceError"]:
        pass
    else:
        raise AssertionError(f"unsafe speech was accepted: {unsafe}")
PY

cat >"$test_dir/fake-ffmpeg" <<'PY'
#!/usr/bin/env python3
import os
import struct
import time


def frame(level):
    return struct.pack("<h", level) * 320

for level, count in ((2400, 15), (0, 25), (2400, 15), (0, 180)):
    for _ in range(count):
        os.write(1, frame(level))
        time.sleep(0.02)
PY
chmod 0755 "$test_dir/fake-ffmpeg"
GRID4X3_VOICE_FFMPEG="$test_dir/fake-ffmpeg" \
GRID4X3_VOICE_RUNTIME_DIR="$test_dir/runtime" \
GRID4X3_VOICE_START_GRACE=0.6 \
GRID4X3_VOICE_START_TIMEOUT=2 \
GRID4X3_VOICE_MAX_SECONDS=4 \
GRID4X3_VOICE_END_SILENCE=0.2 \
GRID4X3_VOICE_MIN_SPEECH=0.18 \
GRID4X3_VOICE_RMS_THRESHOLD=1000 \
python3 - "$repo_dir/bin/grid4x3-voice" <<'PY'
import runpy
import shutil
import sys
import wave

voice_module = runpy.run_path(sys.argv[1])
private_dir, audio_path = voice_module["capture_audio"]()
try:
    with wave.open(str(audio_path), "rb") as audio:
        assert audio.getnframes() / audio.getframerate() >= 1.0
finally:
    shutil.rmtree(private_dir)
PY

# Once Jarvis fires, the same open microphone stream records a command until
# natural silence. No popup or keyboard input participates in this path.
GRID4X3_VOICE_START_TIMEOUT=1 \
GRID4X3_VOICE_MAX_SECONDS=2 \
GRID4X3_VOICE_END_SILENCE=0.16 \
GRID4X3_VOICE_RMS_THRESHOLD=1000 \
python3 - "$repo_dir/bin/grid4x3-voice" <<'PY'
import io
import runpy
import struct
import sys

voice = runpy.run_path(sys.argv[1])
frame = lambda level: struct.pack("<h", level) * 1280

class Process:
    stdout = io.BytesIO(frame(2200) * 4 + frame(0) * 3)
    stderr = io.BytesIO()

frames = voice["command_after_wake"](Process(), [25] * 20)
assert len(frames) == 6
PY

if "$repo_dir/bin/grid4x3-voice" parse \
    'run this without a terminal' >/dev/null 2>&1; then
    echo "FAIL voice: destination-free transcript was accepted" >&2
    exit 1
fi

mapfile -t ordered_panes < <(
    tmux -S "$socket" list-panes -t "$window_id" \
        -F $'#{pane_top}\t#{pane_left}\t#{pane_id}\t#{@grid4x3_slot}' |
        sort -n -k1,1 -k2,2
)
[[ "${#ordered_panes[@]}" == "12" ]]
for index in "${!ordered_panes[@]}"; do
    IFS=$'\t' read -r _top _left _pane slot <<<"${ordered_panes[$index]}"
    [[ "$slot" == "$((index + 1))" ]]
done

IFS=$'\t' read -r _top _left pane_eleven _slot <<<"${ordered_panes[10]}"
IFS=$'\t' read -r _top _left pane_twelve _slot <<<"${ordered_panes[11]}"
IFS=$'\t' read -r _top _left pane_one _slot <<<"${ordered_panes[0]}"
active_before="$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{pane_id}'
)"
layout_before="$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{window_layout}'
)"

# A recognized agent receives literal text plus Enter. Shell metacharacters
# must never be interpreted by the routing process itself.
install -m 0755 /bin/cat "$test_dir/codex"
tmux -S "$socket" respawn-pane -k -t "$pane_eleven" "$test_dir/codex"
tmux -S "$socket" select-pane -t "$pane_eleven" -T 'builder | release review'
sleep 0.1

# Jarvis controls map spoken tmux actions to explicit state transitions. Zoom
# is idempotent, focus preserves the current zoom mode, grid view only unzooms,
# and no pane process or underlying layout is replaced.
processes_before_controls="$(
    tmux -S "$socket" list-panes -t "$window_id" -F '#{pane_id}\t#{pane_pid}' |
        sort
)"
"$repo_dir/bin/grid4x3-voice" route "$socket" "$window_id" \
    'enlarge terminal release review' >/dev/null
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" \
        $'#{pane_id}\t#{window_zoomed_flag}'
)" == "$pane_eleven"$'\t1' ]]
"$repo_dir/bin/grid4x3-voice" route "$socket" "$window_id" \
    'zoom terminal eleven' >/dev/null
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" \
        $'#{pane_id}\t#{window_zoomed_flag}'
)" == "$pane_eleven"$'\t1' ]]
"$repo_dir/bin/grid4x3-voice" route "$socket" "$window_id" \
    'focus terminal twelve' >/dev/null
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" \
        $'#{pane_id}\t#{window_zoomed_flag}'
)" == "$pane_twelve"$'\t1' ]]
"$repo_dir/bin/grid4x3-voice" route "$socket" "$window_id" \
    'grid view' >/dev/null
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" \
        $'#{pane_id}\t#{window_zoomed_flag}'
)" == "$pane_twelve"$'\t0' ]]
"$repo_dir/bin/grid4x3-voice" route "$socket" "$window_id" \
    'focus terminal one' >/dev/null
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{pane_id}'
)" == "$pane_one" ]]

if "$repo_dir/bin/grid4x3-voice" route "$socket" "$window_id" \
    'enlarge terminal thirteen' >/dev/null 2>&1; then
    echo "FAIL voice: out-of-range tmux control was accepted" >&2
    exit 1
fi
if "$repo_dir/bin/grid4x3-voice" route "$socket" "$window_id" \
    'rename terminal twelve to release review' >/dev/null 2>&1; then
    echo "FAIL voice: duplicate voice title was accepted" >&2
    exit 1
fi

"$repo_dir/bin/grid4x3-voice" route "$socket" "$window_id" \
    'change the title of terminal twelve to deployment shell' >/dev/null
[[ "$(
    tmux -S "$socket" show-options -pqv -t "$pane_twelve" @pane_label
)" == 'deployment shell' ]]
[[ "$(
    tmux -S "$socket" display-message -p -t "$pane_twelve" '#{pane_title}'
)" == 'deployment shell' ]]
"$repo_dir/bin/grid4x3-voice" route "$socket" "$window_id" \
    'clear title terminal deployment shell' >/dev/null
[[ -z "$(
    tmux -S "$socket" show-options -pqv -t "$pane_twelve" @pane_label
)" ]]
tmux -S "$socket" select-pane -t "$pane_twelve" -T 'shell fixture'
tmux -S "$socket" select-pane -t "$active_before"
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{window_layout}'
)" == "$layout_before" ]]
[[ "$(
    tmux -S "$socket" list-panes -t "$window_id" -F '#{pane_id}\t#{pane_pid}' |
        sort
)" == "$processes_before_controls" ]]

literal_prompt="terminal eleven, run \$(touch x) and \`touch y\`"
GRID4X3_VOICE_AGENT_COMMANDS=codex \
    "$repo_dir/bin/grid4x3-voice" route "$socket" "$window_id" \
    "$literal_prompt" \
    >/dev/null
sleep 0.1
capture="$(tmux -S "$socket" capture-pane -p -t "$pane_eleven")"
grep -Fq "run \$(touch x) and \`touch y\`" <<<"$capture"
[[ ! -e "$marker_one" && ! -e "$marker_two" ]]

# The exact pane title, or the suffix after a visual pipe separator, resolves
# to the same stable pane. The recognized agent is submitted automatically.
GRID4X3_VOICE_AGENT_COMMANDS=codex \
    "$repo_dir/bin/grid4x3-voice" route "$socket" "$window_id" \
    'terminal release review inspect the title route' >/dev/null
sleep 0.1
tmux -S "$socket" capture-pane -p -t "$pane_eleven" |
    grep -Fq 'inspect the title route'

# A spoken route to a recognized agent adds an explicit one-time Piper handoff.
# Normal typed/CLI routing remains unchanged and no terminal output is scraped.
GRID4X3_VOICE_AGENT_COMMANDS=codex \
    "$repo_dir/bin/grid4x3-voice" route "$socket" "$window_id" \
    --voice-reply 'terminal eleven, report back by voice' >/dev/null
sleep 0.1
tmux -S "$socket" capture-pane -p -t "$pane_eleven" |
    grep -Fq 'grid4x3-voice say'

tmux -S "$socket" select-pane -t "$pane_twelve" -T 'release review'
if GRID4X3_VOICE_AGENT_COMMANDS=codex \
    "$repo_dir/bin/grid4x3-voice" route "$socket" "$window_id" \
    'terminal release review, this must not route' >/dev/null 2>&1; then
    echo "FAIL voice: ambiguous terminal title was accepted" >&2
    exit 1
fi
tmux -S "$socket" select-pane -t "$pane_twelve" -T 'shell fixture'
tmux -S "$socket" select-pane -t "$pane_twelve" -T 'thirteen'
if "$repo_dir/bin/grid4x3-voice" route "$socket" "$window_id" \
    'terminal thirteen, this must stay out of range' >/dev/null 2>&1; then
    echo "FAIL voice: out-of-range number was treated as a title" >&2
    exit 1
fi
tmux -S "$socket" select-pane -t "$pane_twelve" -T 'shell fixture'
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{pane_id}'
)" == "$active_before" ]]
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{window_layout}'
)" == "$layout_before" ]]

# An unknown foreground command receives a paste but never Enter. This keeps a
# dictated shell command inert until the user reviews it in that pane.
tmux -S "$socket" respawn-pane -k -t "$pane_twelve" \
    "cd '$workspace' && exec bash --noprofile --norc"
sleep 0.1
GRID4X3_VOICE_AGENT_COMMANDS=codex \
    "$repo_dir/bin/grid4x3-voice" route "$socket" "$window_id" \
    "terminal twelve, touch $marker_one" >/dev/null
sleep 0.1
[[ ! -e "$marker_one" ]]
tmux -S "$socket" send-keys -t "$pane_twelve" C-u

# The shortcut's listen path can be tested without a microphone or model. It
# still uses the real parser, slot lookup, buffer paste, and submit policy.
GRID4X3_VOICE_TEST_TRANSCRIPT='terminal eleven, inspect the current diff' \
GRID4X3_VOICE_AGENT_COMMANDS=codex \
GRID4X3_VOICE_RECEIPT_SECONDS=0 \
    "$repo_dir/bin/grid4x3-voice" listen "$socket" "$window_id" >/dev/null
sleep 0.1
tmux -S "$socket" capture-pane -p -t "$pane_eleven" |
    grep -Fq 'inspect the current diff'

# A missing or corrupt slot is repaired from the underlying visual layout even
# when a non-top-left pane is zoomed. Focus, zoom, IDs, and layout stay intact.
tmux -S "$socket" resize-pane -Z -t "$pane_twelve"
zoomed_active="$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{pane_id}'
)"
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{window_zoomed_flag}'
)" == "1" ]]
tmux -S "$socket" set-option -pu -t "$pane_eleven" @grid4x3_slot
"$repo_dir/bin/grid4x3-voice" ensure-slots "$socket" "$window_id" >/dev/null
[[ "$(
    tmux -S "$socket" show-options -pqv -t "$pane_eleven" @grid4x3_slot
)" == "11" ]]
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{pane_id}'
)" == "$zoomed_active" ]]
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{window_layout}'
)" == "$layout_before" ]]
[[ "$(
    tmux -S "$socket" display-message -p -t "$window_id" '#{window_zoomed_flag}'
)" == "1" ]]
tmux -S "$socket" resize-pane -Z -t "$zoomed_active"

# Exercise the private Unix-socket protocol with a synthetic model module. No
# network, microphone, or real model weights are involved in this test.
mkdir -p "$test_dir/fake-python" "$test_dir/models"
cat >"$test_dir/fake-python/faster_whisper.py" <<'PY'
class Segment:
    text = " terminal eleven, protocol test "
    avg_logprob = -0.1


class WhisperModel:
    def __init__(self, *args, **kwargs):
        pass

    def transcribe(self, *args, **kwargs):
        return iter([Segment()]), object()
PY
printf 'synthetic audio' >"$test_dir/audio.wav"
chmod 0600 "$test_dir/audio.wav"
server_socket="$test_dir/voice.sock"
PYTHONPATH="$test_dir/fake-python" \
    python3 "$repo_dir/bin/grid4x3-voice-server" \
    --serve \
    --socket "$server_socket" \
    --model fixture \
    --model-dir "$test_dir/models" \
    --device cpu \
    --compute-type int8 \
    --idle-timeout 30 &
server_pid=$!
for _ in {1..50}; do
    [[ -S "$server_socket" ]] && break
    sleep 0.02
done
[[ -S "$server_socket" ]]
python3 - "$server_socket" "$test_dir/audio.wav" <<'PY'
import json
import socket
import sys

client = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
client.connect(sys.argv[1])
client.sendall(
    json.dumps(
        {"action": "transcribe", "audio_path": sys.argv[2], "language": "en"}
    ).encode("utf-8")
    + b"\n"
)
response = json.loads(client.makefile("rb").readline())
assert response["ok"] is True
assert response["text"] == "terminal eleven, protocol test"
assert response["average_log_probability"] == -0.1
PY

# Exercise the separate Piper broker with a synthetic voice and player. Text is
# delivered only over a private Unix socket, and the wake-suspension marker is
# present during playback and removed afterward.
mkdir -p "$test_dir/fake-piper/piper" "$test_dir/piper-models" \
    "$test_dir/speech-runtime"
chmod 0700 "$test_dir/speech-runtime"
cat >"$test_dir/fake-piper/piper/__init__.py" <<'PY'
class Voice:
    def synthesize_wav(self, text, wav_file):
        assert text == "The requested work is complete."
        wav_file.setnchannels(1)
        wav_file.setsampwidth(2)
        wav_file.setframerate(22050)
        wav_file.writeframes(b"\x00\x00" * 220)


class PiperVoice:
    @staticmethod
    def load(path, use_cuda=False):
        assert path.endswith("en_US-norman-medium.onnx")
        assert use_cuda is False
        return Voice()
PY
printf 'model' >"$test_dir/piper-models/en_US-norman-medium.onnx"
printf '{}' >"$test_dir/piper-models/en_US-norman-medium.onnx.json"
cat >"$test_dir/fake-player" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
[[ -f "$GRID4X3_TEST_ACTIVE" ]]
IFS= read -r wav_path
[[ -f "$wav_path" ]]
printf '%s\n' "$wav_path" >"$GRID4X3_TEST_PLAYER_CALL"
SH
chmod 0755 "$test_dir/fake-player"
speech_socket="$test_dir/speech-runtime/speech.sock"
speech_pid_file="$test_dir/speech-runtime/speech.pid"
speech_active_file="$test_dir/speech-runtime/speech-active"
GRID4X3_TEST_ACTIVE="$speech_active_file" \
GRID4X3_TEST_PLAYER_CALL="$test_dir/player-call" \
PYTHONPATH="$test_dir/fake-piper" \
    python3 "$repo_dir/bin/grid4x3-speech-server" \
    --serve \
    --socket "$speech_socket" \
    --pid-file "$speech_pid_file" \
    --active-file "$speech_active_file" \
    --voice en_US-norman-medium \
    --model-dir "$test_dir/piper-models" \
    --player "$test_dir/fake-player" \
    --idle-timeout 30 &
speech_server_pid=$!
for _ in {1..50}; do
    [[ -S "$speech_socket" ]] && break
    sleep 0.02
done
[[ -S "$speech_socket" ]]
python3 - "$speech_socket" <<'PY'
import json
import socket
import sys


def request(payload):
    client = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    client.connect(sys.argv[1])
    client.sendall(json.dumps(payload).encode("utf-8") + b"\n")
    response = json.loads(client.makefile("rb").readline())
    client.close()
    return response


assert request({"action": "ping"}) == {"ok": True}
assert request(
    {"action": "speak", "text": "The requested work is complete."}
) == {"ok": True}
PY
[[ -s "$test_dir/player-call" ]]
grep -Fq -- '/reply.wav' "$test_dir/player-call"
[[ ! -e "$speech_active_file" ]]

printf 'PASS voice: slots titles tmux-controls safe-routing voice-handoff local-stt-and-tts-protocols\n'
