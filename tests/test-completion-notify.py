#!/usr/bin/env python3
"""Regression tests for explicit task-completion notification behavior."""

from __future__ import annotations

from importlib.machinery import SourceFileLoader
from importlib.util import module_from_spec, spec_from_loader
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest import mock


REPO_DIR = Path(__file__).resolve().parents[1]
SCRIPT = REPO_DIR / "bin/tmux-completion-notify"


def load_script():
    loader = SourceFileLoader("tmux_completion_notify", str(SCRIPT))
    spec = spec_from_loader(loader.name, loader)
    if spec is None:
        raise RuntimeError("could not load tmux-completion-notify")
    module = module_from_spec(spec)
    loader.exec_module(module)
    return module


class CompletionNotifyTests(unittest.TestCase):
    def setUp(self) -> None:
        self.module = load_script()

    def test_automatic_turn_event_is_ignored(self) -> None:
        with mock.patch.object(
            self.module.sys,
            "argv",
            ["tmux-completion-notify", '{"type":"agent-turn-complete"}'],
        ), mock.patch.object(self.module.subprocess, "run") as run:
            self.assertEqual(self.module.main(), 0)
        run.assert_not_called()

    def test_explicit_completion_uses_selected_pane_check(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            home = Path(directory)
            marker = home / ".local/bin/tmux-pane-bell"
            marker.parent.mkdir(parents=True)
            marker.write_text("fixture\n", encoding="utf-8")

            environment = {
                "HOME": str(home),
                "TMUX": "/tmp/grid4x3-test.sock,123,0",
                "TMUX_PANE": "%42",
            }
            completed = subprocess.CompletedProcess([], 0)
            with mock.patch.dict(
                self.module.os.environ,
                environment,
                clear=True,
            ), mock.patch.object(
                self.module.Path,
                "home",
                return_value=home,
            ), mock.patch.object(
                self.module.sys,
                "argv",
                ["tmux-completion-notify", "--complete"],
            ), mock.patch.object(
                self.module.subprocess,
                "run",
                return_value=completed,
            ) as run:
                self.assertEqual(self.module.main(), 0)

            run.assert_called_once()
            self.assertEqual(
                run.call_args.args[0],
                [
                    str(marker),
                    "mark",
                    "/tmp/grid4x3-test.sock",
                    "%42",
                    "done",
                    "0",
                ],
            )


if __name__ == "__main__":
    unittest.main()
