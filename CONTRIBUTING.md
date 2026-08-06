# Contributing

Keep changes portable, narrowly related to the 4 × 3 tmux workspace, and free
of personal runtime data.

Before opening a change:

```bash
./tests/test-static.sh
./tests/test-install.sh
./tests/test-agents.sh
./tests/test-layout.sh
./tests/test-pane-bell.sh
./tests/test-voice.sh
python3 ./tests/test-completion-notify.py
./tests/test-privacy.sh
```

Do not commit screenshots of real terminals, saved tmux sessions, absolute
home paths, hostnames, project names, credentials, logs, shell history, or
generated state. Use synthetic examples when documentation needs a visual.

Changes should preserve these guarantees:

- exactly 12 panes arranged as four columns and three rows
- safe reuse of an existing named session
- no mutation of unrelated tmux sessions
- no network calls, telemetry, or hidden dependency installation
- no persisted pane contents
- no persisted microphone audio or voice transcripts
