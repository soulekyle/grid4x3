# Privacy boundary

grid4x3 is intentionally a small local tool. It creates a tmux layout and, when
enabled, stores only the metadata needed by the optional persistence plugins.

## Repository boundary

Safe repository content includes source code, synthetic documentation,
configuration fragments, and isolated tests.

The repository must not contain:

- terminal output, shell history, or pane scrollback
- saved tmux sessions or persistence snapshots
- usernames, hostnames, project names, or absolute home paths
- access methods, network topology, or device-specific configuration
- credentials, tokens, private keys, environment files, or logs
- generated caches and compiled files

## Runtime boundary

The core launcher writes no logs and makes no network requests. tmux owns the
live session state.

Optional persistence writes local metadata beneath
`~/.local/share/tmux/resurrect`. Snapshot permissions are tightened to `0600`
and the parent directory to `0700`. Pane-content capture is disabled by the
included configuration.

Working directories and pane labels may still be present in local persistence
snapshots. Treat those snapshots as private runtime data and never commit them.

Completion markers store only `done` or `failed` as in-memory tmux options.
The optional prompt integration does not record commands, output, paths, or
prompt text, and no included helper sends notifications over the network.

Voice support is separately opt-in. The normal installer does not install a
speech runtime or download model weights. `grid4x3-voice setup` performs that
explicit networked installation into private local data directories and
enables the local Jarvis listener for future grid starts. `Prefix` + `V`
disables or re-enables it. The listener continuously evaluates short
microphone frames locally for the wake phrase but does not save them. After a
wake, command samples are held in memory and then written to a mode-`0600`
temporary WAV beneath a mode-`0700` runtime directory. The file is removed
immediately after local transcription. The warm inference service uses only a
current-user Unix socket. Neither process listens on TCP, retains audio, logs
transcripts, or calls a remote speech API after setup.

A successfully routed transcript becomes input in the selected terminal, just
as if the user had typed it. That destination program may have its own history,
logging, or network behavior; grid4x3 does not change those policies.

## Public release checklist

Before publishing a revision:

1. Run the complete test list in the README.
2. Inspect the complete staged diff.
3. Inspect the commit author name and email.
4. Scan tracked files and the full Git history for secrets and identifiers.
5. Confirm the remote visibility and public file list after pushing.
