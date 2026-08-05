# Repository operating rules

This public repository is the portable grid4x3 product. It owns reusable tmux
configuration, generic launchers, installation logic, public documentation,
and privacy-safe tests. It is not a mirror of any personal runtime.

## Repository boundaries

- This repository owns host-neutral behavior that another user can install
  without a specific machine or private service.
- The private dotfiles repository owns personal WSL/Linux configuration,
  helper scripts, terminal profiles, and Codex configuration policy.
- The private mobile-integration repository owns the phone/PWA and
  remote-access layer.
- Do not add personal paths, usernames, hostnames, project inventories,
  Tailscale names, service credentials, terminal output, transcripts, session
  state, or private mobile implementation.
- Port a useful personal feature deliberately: generalize it, document the
  public contract, and test it here. Never synchronize repositories by copying
  entire files or branches between them.

If one task requires coordinated private and public changes, use independent
clean worktrees and PRs. Link those PRs, but keep each repository's diff within
its ownership boundary. Do not call the work complete until required PRs are
merged and the corresponding canonical local `main` checkouts match their
remotes.

## Safe change workflow

1. Fetch `origin/main` and create an isolated worktree.
2. Confirm the proposed behavior is portable and contains no private runtime
   state before implementation.
3. Preserve unrelated work and stage explicit paths; never use `git add -A`.
4. Test only with disposable homes and tmux sockets. Never point public tests
   at the user's live tmux server or personal configuration.
5. Publish through a PR. Carry the PR through its required gates and merge it,
   then fetch and fast-forward the canonical checkout and confirm it matches
   `origin/main`.

## GitHub lifecycle

- A request to publish, make, open, or submit a PR—or to merge work to Git—is
  an end-to-end request. Codex should push, open a ready-for-review PR, monitor
  and repair its gates, merge it, and verify both GitHub and local `main`.
- Stop before merge only when the user explicitly requests a draft or says not
  to merge, or when a genuine required external gate cannot be satisfied.
- Do not push directly to the default branch unless the user explicitly asks
  for that different workflow.

## Required verification

- Run `git diff --check`.
- Run `./tests/test-static.sh`, `./tests/test-install.sh`,
  `./tests/test-agents.sh`, `./tests/test-layout.sh`, and
  `./tests/test-privacy.sh` for implementation changes.
- For documentation-only changes, run at least the static and privacy checks
  and explain why runtime tests were not required.
- Review the complete staged diff for private identifiers before publication.
- Before completion, verify the clean canonical local `main` SHA,
  `origin/main` SHA, and merged GitHub PR SHA agree.
