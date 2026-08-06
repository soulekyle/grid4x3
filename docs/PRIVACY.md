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

## Public release checklist

Before publishing a revision:

1. Run the complete test list in the README.
2. Inspect the complete staged diff.
3. Inspect the commit author name and email.
4. Scan tracked files and the full Git history for secrets and identifiers.
5. Confirm the remote visibility and public file list after pushing.
