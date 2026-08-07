<p align="center">
  <img src="assets/grid4x3.svg" alt="grid4x3: a twelve-pane terminal grid" width="860">
</p>

# grid4x3

A deterministic four-column by three-row tmux workspace.

Run one command to create twelve evenly organized panes in the current
directory. Running it again reuses the same session instead of creating a
duplicate.

```text
┌────────┬────────┬────────┬────────┐
│   1    │   2    │   3    │   4    │
├────────┼────────┼────────┼────────┤
│   5    │   6    │   7    │   8    │
├────────┼────────┼────────┼────────┤
│   9    │   10   │   11   │   12   │
└────────┴────────┴────────┴────────┘
```

## Included

- An exact 4 × 3 layout launcher
- Current-directory inheritance for every pane
- Idempotent session reuse
- Optional initial canvas sizing
- Persistent, user-defined pane labels
- Persistent pane- and row-level project-border colours
- An opinionated statusless Catppuccin Mocha tmux profile
- Done/failed completion markers with a pane inbox
- A discoverable shortcut menu
- On-demand agent overview and reversible left status sidebar
- Optional local Jarvis routing and Piper replies by terminal number or title
- Optional tmux-resurrect and tmux-continuum integration
- Isolated install, layout, label, agent, voice, static-analysis, and privacy checks

The repository has no host inventory, project names, terminal output, saved
sessions, shell history, remote-access setup, credentials, analytics, or
telemetry.

## Requirements

- tmux 3.4 or newer
- Bash 4.3 or newer
- Python 3.10 or newer for pane labels and agent views
- Perl 5 and `flock` (normally provided by Perl and util-linux on Linux)

The optional voice feature additionally requires FFmpeg with PulseAudio input.
Voice replies use built-in Windows PowerShell under WSL, or `paplay`,
`pw-play`, `aplay`, or `ffplay` on native Linux.
The optional audio-device menu requires WSL and built-in Windows PowerShell.
Its explicit setup command installs
[faster-whisper](https://github.com/SYSTRAN/faster-whisper) into an isolated
local environment, installs [Piper](https://github.com/OHF-Voice/piper1-gpl),
and downloads the selected Whisper and Piper models. The normal installer does
none of these.

## Install

```bash
./install.sh
```

Then add the core configuration to `~/.tmux.conf`:

```tmux
source-file ~/.config/tmux/grid4x3.conf
```

Reload tmux:

```bash
tmux source-file ~/.tmux.conf
```

Start the grid from any directory:

```bash
grid4x3
```

The installer copies the launcher, agent view, shortcut and project-border
menus, completion-marker helpers, pane metadata helper, status guard, and
Resurrect wrapper into `~/.local/bin`. It installs tmux fragments into
`~/.config/tmux` and an optional Bash integration snippet into
`~/.config/grid4x3`. It does not edit shell files, edit `~/.tmux.conf`,
download plugins, or send data anywhere.

grid4x3 does not edit terminal-emulator profiles, fonts, window padding, shell
prompts, or Codex preferences. Its tmux fragment supplies the statusless
Catppuccin Mocha palette and grid controls inside tmux.

## Shortcuts

After sourcing `grid4x3.conf`, use the normal tmux prefix followed by:

| Key | Action |
| --- | --- |
| `e` | Name or clear the active pane |
| `T` | Name or clear the active pane (alternate binding) |
| `k` | Clear the active pane label |
| `K` | Clear every label in the current window |
| `Ctrl-B` | Open the project-border colour menu |
| `B` | Send a literal prefix to the active program |
| `h` | Open the discoverable Grid4x3 shortcut menu |
| `u` | Visit the next pane with a completion marker |
| `U` | Clear every completion marker |
| `A` | Open the metadata-only agent overview |
| `S` | Toggle the left agent-status sidebar |
| `V` | Toggle the popup-free Jarvis listener |
| `X` | Stop the current Piper voice reply |
| `M` | Choose the Windows microphone or speaker output |
| Arrow keys | Move between panes |
| `o` | Move to the next pane |

Labels are stored separately from application-controlled pane titles, so a
program cannot accidentally replace them.

Project colours can be assigned to one pane or every pane in the same visual
row. They are stored as tmux metadata and saved alongside labels when optional
Resurrect integration is enabled. The selected pane remains cyan; failed and
completed work temporarily takes visual priority over the project colour.

The agent overview detects common foreground agent commands from tmux metadata
and labels top-level panes as `OPEN`, `DONE`, or `NEEDS ATTENTION`. It never
reads pane output, process arguments, prompts, or transcripts. When the local
`swarm` skill is installed, the view also shows its privacy-minimal
native-subagent hook state, including role, status, and elapsed time.

The sidebar is off by default. While open it temporarily adds a thirteenth,
full-height pane on the left without taking focus. Press `Prefix` + `S` again
to close it. grid4x3 restores the exact saved layout only when the original
twelve pane IDs still match, so it will not force a stale layout over pane
changes made while the sidebar was open. The sidebar is desktop-only and
refuses to open while the window is zoomed. Select a listed agent key to close
the sidebar, restore the grid, and focus that existing agent pane. Open the
sidebar from the lead Codex pane and press `a` to restore the grid and open
Codex's native `/agent` thread switcher.

## Optional Windows audio menu

Under WSL, press `Prefix` + `M` to open a keyboard-driven list of active
Windows microphones and speaker outputs. The current multimedia default is
marked with a dot. Use the arrow keys or `j`/`k`, press `Enter` to select, and
press `Prefix` + `M` again, `q`, or `Escape` to close the popup. A selection
updates the Console, Multimedia, and Communications defaults together so WSLg
voice capture and Windows playback use the same chosen endpoints.

The menu uses the built-in Windows PowerShell and Core Audio APIs. It installs
no Windows module, requires no administrator access, stores no device names,
and changes nothing until a device is selected. On non-WSL systems it exits
with an explanatory message.

## Optional local voice routing

Voice routing is local and off until its isolated runtime and models are
installed explicitly:

```bash
grid4x3-voice setup --device auto
grid4x3-voice doctor
```

Setup also installs Piper in the same private runtime and downloads the
`en_US-norman-medium` reply voice. Existing Jarvis installations can add only
the reply layer with `grid4x3-voice setup-tts`. Override the Piper voice during
either setup with `--tts-voice`; review that voice's model card before using a
different model.

On a CUDA-capable machine, automatic setup selects the accurate `large-v3`
model with float16 inference. CPU-only setup selects `small.en` with int8
inference. Override either choice with `--device`, `--model`, or
`--compute-type`. Model downloads can be several gigabytes; setup displays the
operation before it begins.

Setup enables a background listener the next time grid4x3 starts. `Prefix` +
`V` toggles it off or on without opening a popup. Say `Hey Jarvis`, pause
briefly, then give a terminal number or exact terminal title followed by the
prompt. Silence ends the command automatically; no keyboard input is needed:

```text
terminal eleven, review the authentication change and run the tests
terminal release review, summarize the current diff
```

Jarvis can also perform a small, deterministic set of tmux controls. These
phrases operate on a terminal number or exact title using tmux directly:

```text
enlarge terminal grid4x3 updates
focus terminal eleven
grid view
change the title of terminal eleven to release review
clear title terminal release review
```

`enlarge` is the voice equivalent of selecting that pane and pressing
`Prefix` + `z`; repeating it leaves the pane enlarged. `focus` selects the pane
without changing whether the window is currently enlarged, and `grid view`
returns an enlarged window to the full grid. Rename and clear-title commands
use the persistent pane-label metadata, so the new title remains compatible
with title routing and optional Resurrect checkpoints. Duplicate spoken titles
are rejected.

The twelve terminal numbers are assigned in visual reading order and stored as
hidden pane metadata, so voice routing remains stable without adding `T1`
through `T12` labels to the pane borders. The assignment is included in
optional Resurrect checkpoints. A temporary agent sidebar is excluded from
numbering. Title routing accepts an exact pane label, an exact tmux title, or
the exact suffix after a `|` separator. For example, `builder | release review`
can be addressed as `terminal release review`. Duplicate titles are rejected
as ambiguous rather than guessed.

The router accepts only `terminal` or `pane`, a number from one through twelve
or an exact title, and a nonempty prompt. It refuses unknown, ambiguous, and
out-of-range destinations. Text is delivered through a tmux buffer so
punctuation and shell metacharacters are literal. Recognized agent programs
(`codex`, `claude`, `gemini`, `aider`, and `opencode`) receive Enter
automatically. Every other program receives the paste without Enter, leaving
dictated shell commands inert for review.

The tmux-control grammar does not execute arbitrary shell commands, inject raw
key sequences, create or kill panes, or restart pane processes. Transcripts
outside the documented control phrases continue through the normal guarded
agent-routing parser.

A spoken request to a recognized agent includes a one-time instruction to send
one short completion summary to `grid4x3-voice say`. The agent writes that
summary to standard input; `grid4x3-voice` does not accept speech text as a
command argument, save it to a transcript, or recover it by scraping terminal
history. The local Piper broker loads on demand and exits after its idle
timeout. Under WSL, Windows' built-in synchronous WAV player follows the
speaker chosen with `Prefix` + `M`.

Voice replies are limited to 600 characters and reject URLs, paths, inline
code, and common secret-like values. They are for short, non-sensitive final
summaries—not arbitrary pane output, progress chatter, questions, or failed and
blocked work. During playback the wake detector keeps draining the microphone
but pauses prediction, then waits through the speaker tail before listening
again. This prevents Piper from waking Jarvis on the same machine. Press
`Prefix` + `X` to stop the current reply. A manual local test is:

```bash
printf '%s\n' 'Grid four by three voice replies are ready.' | grid4x3-voice say
```

The listener uses openWakeWord's included `hey_jarvis` model. Saying only
`Jarvis` can work, but `Hey Jarvis` is the more reliable trigger for the stock
model. Whisper starts on the first command, stays warm for its idle timeout,
then releases its model memory while the lightweight wake listener continues.
Audio uses a private temporary file that is deleted after transcription;
audio and transcripts are not logged or sent over the network. Test capture
without routing with:

```bash
grid4x3-voice check-mic
```

`grid4x3-voice wake-status` reports whether the listener is running, and
`grid4x3-voice wake-stop` disables it. `grid4x3-voice speech-status` reports
whether Piper is ready or speaking; `speech-stop` stops playback and releases
the broker. openWakeWord's code is Apache-2.0, while
its included pretrained models—including Hey Jarvis—are CC BY-NC-SA 4.0 and
intended for noncommercial use. grid4x3 downloads the model during setup and
does not redistribute it. Piper is installed as a separate GPL-3.0-or-later
runtime dependency. The default Norman voice was trained from scratch on
public-domain LibriVox recordings; its model and model card are downloaded at
setup time and are not redistributed by grid4x3.

### Optional full-duplex PersonaPlex conversations

After the base voice setup works, an NVIDIA GPU can add a headless local
[PersonaPlex](https://github.com/NVIDIA/personaplex) conversational layer. It
keeps listening while it talks, supports natural interruptions, and supplies
the immediate Jarvis voice. The gated model is approximately 17 GB, so first
accept the [NVIDIA model terms on Hugging
Face](https://huggingface.co/nvidia/personaplex-7b-v1) and authenticate through
the Hugging Face CLI without placing a token in Grid4x3 configuration:

```bash
hf auth login
grid4x3-voice setup-conversation --accept-nvidia-model-license
grid4x3-voice doctor
```

Conversation setup is deliberately separate from `grid4x3-voice setup`. It
creates a second private virtual environment because PersonaPlex pins a
different PyTorch stack, installs NVIDIA's MIT-licensed source at a reviewed
commit, and downloads model revision
`fdaf4090a61cb315c138a1faee287ffd6c716309`. Grid4x3 does not redistribute the
source, weights, or voice embeddings. The setup flag records only that the
installer was intentionally invoked after the model terms were reviewed; no
Hugging Face token is saved in `voice.json` or passed on a command line.

The setup retains NVIDIA's CPU-offload option, but the pinned upstream build
has only been validated here on a 24 GB RTX 4090; do not assume it makes
smaller GPUs compatible. A GPU with enough memory can opt out during setup with
`--no-cpu-offload`. The wrapper reserves 4 GiB from NVIDIA's layer planner for
codec/warmup headroom.
Before PersonaPlex loads, Grid4x3 stops the one-shot `large-v3` GPU service.
Conversational commands use a separate `small.en` int8 CPU Whisper service, so
deterministic terminal verification never competes with PersonaPlex for VRAM.
The default voice is `NATM1.pt`; another voice from NVIDIA's fixed `NATF0`-`NATF3`,
`NATM0`-`NATM3`, `VARF0`-`VARF4`, or `VARM0`-`VARM4` bundle can be selected with
`--voice`.

Once configured, `Prefix` + `V` starts the lightweight Hey Jarvis detector and
preloads PersonaPlex. The first load can take several minutes. Say `Hey
Jarvis`, then continue talking normally—there is no popup, button, Enter key,
or fixed one-command recording window. Say `Goodbye Jarvis`, `Jarvis stop
listening`, or `end the conversation` to return to wake-word mode. The same
terminal-number, exact-title, and deterministic tmux-control phrases work
during a conversation.

PersonaPlex never controls tmux and its generated text is deliberately
discarded. The microphone stream is segmented locally and passed through the
existing Whisper service a second time; only that transcript can reach the
guarded Grid4x3 parser and executor. During PersonaPlex playback, command
segmentation is paused so speaker echo cannot become a terminal action. Agent
prompts retain the guarded Piper completion handoff. When Piper reads an
agent's final summary, the conversational client sends silence to PersonaPlex,
drops overlapping model audio, and waits through a speaker tail before
resuming. `Prefix` + `X` still stops Piper.

The model service is forced to `127.0.0.1` by a Grid4x3 wrapper because the
reviewed upstream server does not currently apply its `--host` option to the
actual bind call. Static web content and public Gradio tunnels are disabled.
Audio, transcripts, generated model text, and terminal output are not logged;
per-utterance WAV files are mode `0600` inside the private runtime and deleted
immediately after Whisper returns.

Useful lifecycle commands are:

```bash
grid4x3-voice conversation-start   # preload now
grid4x3-voice conversation-status
grid4x3-voice conversation-stop    # release model memory
grid4x3-voice conversation-disable # keep one-shot Whisper/Piper Jarvis
```

If PersonaPlex cannot load, the listener reports that conversation is
unavailable and keeps the existing one-shot Jarvis path active. Piper also
remains the voice-back layer when conversational mode is disabled.

## Completion markers

The tmux profile includes a small done/failed inbox. Mark a background
pane directly with:

```bash
tmux-pane-bell mark "${TMUX%%,*}" "$TMUX_PANE" done
tmux-pane-bell mark "${TMUX%%,*}" "$TMUX_PANE" failed
```

A marker is suppressed when that exact pane is already selected in a focused
tmux client. Selecting a marked pane clears it; `Prefix` + `u` visits the next
marked pane and `Prefix` + `U` clears the inbox.

To mark interactive Bash commands when they return to the prompt, add this
explicit line to `~/.bashrc` after installation:

```bash
source "${XDG_CONFIG_HOME:-$HOME/.config}/grid4x3/grid4x3-notify.bash"
```

The snippet ignores the first prompt and only marks a pane after a history
entry finishes. It does not read, store, or transmit the command or its output.

`tmux-completion-notify --complete` provides an explicit completion signal for
agent workflows. Other arguments, including generic turn-complete callbacks,
are deliberately ignored because a response turn may only be progress, a
question, or a blocked handoff.

## Configuration

The launcher accepts a small set of optional environment variables:

| Variable | Default | Purpose |
| --- | --- | --- |
| `GRID4X3_SOCKET` | tmux default | Use a specific tmux socket |
| `GRID4X3_SESSION` | `grid4x3` | Session name |
| `GRID4X3_ROOT` | current directory | Starting directory for every pane |
| `GRID4X3_START_SIZE` | tmux default | Initial canvas, such as `200x60` |
| `GRID4X3_NO_ATTACH` | `0` | Create or verify the grid without attaching |
| `GRID4X3_SKIP_RESTORE` | `0` | Skip the optional restore wait |
| `GRID4X3_AGENT_PANEL_WIDTH` | `20%` | Agent Deck width; accepts 1%-49% or columns |
| `GRID4X3_VOICE_AUDIO_SOURCE` | PulseAudio `default` | Microphone source used by FFmpeg |
| `GRID4X3_VOICE_AGENT_COMMANDS` | common agent CLIs | Comma-separated commands safe to auto-submit |
| `GRID4X3_VOICE_END_SILENCE` | `0.8` | Seconds of silence that ends capture |
| `GRID4X3_VOICE_IDLE_TIMEOUT` | `900` | Seconds before the warm local model exits |
| `GRID4X3_CONVERSATION_INACTIVITY` | `60` | Quiet seconds before a PersonaPlex session returns to wake mode |
| `GRID4X3_CONVERSATION_MAX_SECONDS` | `600` | Hard limit for one full-duplex conversation |
| `GRID4X3_CONVERSATION_RMS_THRESHOLD` | `650` | Trusted-command speech threshold during a conversation |
| `GRID4X3_PERSONAPLEX_START_TIMEOUT` | `600` | Maximum seconds allowed for local model preload |
| `GRID4X3_PERSONAPLEX_GPU_RESERVE_MIB` | `4096` | GPU headroom held back from PersonaPlex's layer planner |

Example:

```bash
GRID4X3_SESSION=demo GRID4X3_START_SIZE=200x60 grid4x3
```

Session names may contain letters, numbers, dots, underscores, and hyphens.

## Optional persistence

Persistence requires
[TPM](https://github.com/tmux-plugins/tpm),
[tmux-resurrect](https://github.com/tmux-plugins/tmux-resurrect), and
[tmux-continuum](https://github.com/tmux-plugins/tmux-continuum).
Install TPM explicitly, then add this second line after the core configuration:

```tmux
source-file ~/.config/tmux/grid4x3-resurrect.conf
```

Install the declared plugins with the TPM install binding. The optional
configuration saves layouts, pane labels, terminal voice slots, and
project-border colours every 15 minutes and attempts a restore when tmux
starts. Saves are serialized so rapid metadata changes cannot race
tmux-resurrect's one-second checkpoint names. Pane-content capture is
explicitly disabled because terminal scrollback can contain sensitive data.

Use `Prefix` + `Ctrl-S` for a manual checkpoint and `Prefix` + `Ctrl-R` to
restore. A checkpoint can restore layout metadata and working directories; it
cannot restore process memory or live connections.

## Test

```bash
./tests/test-static.sh
./tests/test-install.sh
./tests/test-agents.sh
./tests/test-layout.sh
./tests/test-pane-bell.sh
./tests/test-voice.sh
./tests/test-audio.sh
python3 ./tests/test-completion-notify.py
./tests/test-privacy.sh
```

The install test uses a temporary home directory. The agent and layout tests
use disposable tmux sockets and remove them when complete. These tests do not
touch existing user configuration or an existing tmux server.

## Privacy model

The public project contains only reusable implementation. Runtime state remains
local and is excluded from version control. See [docs/PRIVACY.md](docs/PRIVACY.md)
for the boundary and a release checklist.

## License

MIT
