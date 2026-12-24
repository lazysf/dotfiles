#!/usr/bin/env python3
"""Unit tests for scripts/configure-wox.py."""

from __future__ import annotations

import importlib.util
import json
import sqlite3
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

REPO_ROOT = Path(__file__).resolve().parents[2]
SCRIPT_PATH = REPO_ROOT / "scripts" / "configure-wox.py"
SETTINGS_PATH = REPO_ROOT / "scripts" / "wox-settings.json"


def load_configure_wox_module():
    spec = importlib.util.spec_from_file_location("configure_wox", SCRIPT_PATH)
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def create_dummy_wox_db(db_path: Path) -> None:
    conn = sqlite3.connect(str(db_path))
    try:
        with conn:
            conn.execute(
                "CREATE TABLE wox_settings (key TEXT PRIMARY KEY, value TEXT)"
            )
            conn.execute(
                "CREATE TABLE events (id INTEGER PRIMARY KEY AUTOINCREMENT, event_type TEXT NOT NULL)"
            )
            conn.executemany(
                "INSERT INTO wox_settings (key, value) VALUES (?, ?)",
                [
                    ("EnableAutoUpdate", "true"),
                    ("EnableAutoBackup", "true"),
                    ("UiDensity", "normal"),
                    (
                        "QueryAliases",
                        '[{"Shortcut":"old","Query":"Legacy","Disabled":false}]',
                    ),
                    ("QueryHistories", '[{"Query":{"QueryText":"keep-me"}}]'),
                    ("ActionedResults", '{"abc":[{"Query":"keep-me"}]}'),
                    ("ThemeId", "custom-theme-id"),
                ],
            )
            conn.execute("INSERT INTO events (event_type) VALUES ('keep-event')")
    finally:
        conn.close()


class ConfigureWoxTests(unittest.TestCase):
    def run_script(
        self,
        settings_path: Path,
        db_path: Path,
        *,
        extra_args: list[str] | None = None,
    ) -> subprocess.CompletedProcess[str]:
        cmd = [
            sys.executable,
            str(SCRIPT_PATH),
            str(settings_path),
            "--db",
            str(db_path),
            "--no-restart",
            "--no-launch-for-init",
        ]
        if extra_args:
            cmd.extend(extra_args)
        return subprocess.run(cmd, check=False, capture_output=True, text=True, timeout=10)

    def test_upsert_and_preserve_unmanaged_data(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            db_path = Path(tmp) / "wox.db"
            create_dummy_wox_db(db_path)

            first = self.run_script(SETTINGS_PATH, db_path)
            self.assertEqual(first.returncode, 0, msg=first.stderr)
            self.assertIn("Updated 16 Wox setting(s)", first.stdout)

            conn = sqlite3.connect(str(db_path))
            try:
                rows = dict(conn.execute("SELECT key, value FROM wox_settings").fetchall())
                events = conn.execute("SELECT event_type FROM events").fetchall()
            finally:
                conn.close()

            self.assertEqual(rows["EnableAnonymousUsageStats"], "false")
            self.assertEqual(rows["EnableAutoBackup"], "false")
            self.assertEqual(rows["EnableAutoUpdate"], "false")
            self.assertEqual(rows["EnableAutostart@darwin"], "true")
            self.assertEqual(rows["EnableAutostart@windows"], "true")
            self.assertEqual(rows["EnableGlance"], "true")
            self.assertEqual(rows["HideGlanceIcon"], "false")
            self.assertEqual(rows["HideOnLostFocus"], "true")
            self.assertEqual(rows["LangCode"], "ja_JP")
            self.assertEqual(rows["LaunchMode"], "continue")
            self.assertEqual(rows["MainHotkey@darwin"], "option+space")
            self.assertEqual(rows["MainHotkey@windows"], "alt+space")
            self.assertEqual(rows["OnboardingFinished"], "true")
            self.assertEqual(rows["ShowPosition"], "mouse_screen")
            self.assertEqual(rows["UiDensity"], "comfortable")

            aliases = json.loads(rows["QueryAliases"])
            self.assertEqual(
                aliases,
                [
                    {"Shortcut": "agy", "Query": "Antigravity", "Disabled": False},
                    {"Shortcut": "cc", "Query": "Claude", "Disabled": False},
                ],
            )

            # Unmanaged settings and other tables must remain intact.
            self.assertEqual(rows["QueryHistories"], '[{"Query":{"QueryText":"keep-me"}}]')
            self.assertEqual(rows["ActionedResults"], '{"abc":[{"Query":"keep-me"}]}')
            self.assertEqual(rows["ThemeId"], "custom-theme-id")
            self.assertEqual(events, [("keep-event",)])

            # Second run must be a no-op.
            second = self.run_script(SETTINGS_PATH, db_path)
            self.assertEqual(second.returncode, 0, msg=second.stderr)
            self.assertIn("already up to date", second.stdout)

    def test_db_path_with_uri_reserved_chars_and_spaces(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            nested = Path(tmp) / "wox #1 config"
            nested.mkdir()
            db_path = nested / "wox.db"
            create_dummy_wox_db(db_path)

            first = self.run_script(SETTINGS_PATH, db_path)
            self.assertEqual(first.returncode, 0, msg=first.stderr)
            self.assertIn("Updated 16 Wox setting(s)", first.stdout)

            second = self.run_script(SETTINGS_PATH, db_path)
            self.assertEqual(second.returncode, 0, msg=second.stderr)
            self.assertIn("already up to date", second.stdout)

    def test_missing_db_skips_cleanly(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            db_path = Path(tmp) / "missing.db"
            res = self.run_script(SETTINGS_PATH, db_path)
            self.assertEqual(res.returncode, 0, msg=res.stderr)
            self.assertIn("Skipping Wox configuration", res.stdout)
            self.assertFalse(db_path.exists())

    def test_invalid_json_top_level_fails(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            bad_json = Path(tmp) / "bad.json"
            bad_json.write_text('["not", "an", "object"]\n', encoding="utf-8")
            db_path = Path(tmp) / "wox.db"
            create_dummy_wox_db(db_path)

            res = self.run_script(bad_json, db_path)
            self.assertNotEqual(res.returncode, 0)
            self.assertIn("top-level JSON value must be an object", res.stderr)

    def test_initial_db_timeout_returns_nonzero(self) -> None:
        mod = load_configure_wox_module()
        with tempfile.TemporaryDirectory() as tmp:
            db_path = Path(tmp) / "never-created.db"
            fake_app = Path(tmp) / "Wox.app"
            fake_app.mkdir()

            with mock.patch.object(mod, "start_wox") as mock_start:
                rc = mod.main(
                    [
                        str(SETTINGS_PATH),
                        "--db",
                        str(db_path),
                        "--app",
                        str(fake_app),
                        "--wait-seconds",
                        "0",
                    ]
                )
            self.assertEqual(rc, 1)
            mock_start.assert_called_once_with(fake_app)

    def test_stop_failure_aborts_before_upsert(self) -> None:
        mod = load_configure_wox_module()
        with tempfile.TemporaryDirectory() as tmp:
            db_path = Path(tmp) / "wox.db"
            fake_app = Path(tmp) / "Wox.app"
            fake_app.mkdir()
            create_dummy_wox_db(db_path)

            with (
                mock.patch.object(mod, "is_wox_running", return_value=True),
                mock.patch.object(mod, "stop_wox", side_effect=RuntimeError("still running")),
                mock.patch.object(mod, "upsert_settings") as mock_upsert,
                mock.patch.object(mod, "start_wox") as mock_start,
            ):
                with self.assertRaises(RuntimeError):
                    mod.main([str(SETTINGS_PATH), "--db", str(db_path), "--app", str(fake_app)])

            mock_upsert.assert_not_called()
            mock_start.assert_not_called()

    def test_rereads_after_stop_to_overwrite_exit_flush(self) -> None:
        mod = load_configure_wox_module()
        with tempfile.TemporaryDirectory() as tmp:
            db_path = Path(tmp) / "wox.db"
            fake_app = Path(tmp) / "Wox.app"
            fake_app.mkdir()
            create_dummy_wox_db(db_path)
            # Pre-populate LangCode with desired value; simulate Wox overwriting it on exit.
            mod.upsert_settings(db_path, {"LangCode": "ja_JP"})

            def simulate_wox_flush_on_exit() -> None:
                mod.upsert_settings(db_path, {"LangCode": "en_US"})

            with (
                mock.patch.object(mod, "is_wox_running", return_value=True),
                mock.patch.object(mod, "stop_wox", side_effect=simulate_wox_flush_on_exit),
                mock.patch.object(mod, "start_wox") as mock_start,
            ):
                rc = mod.main([str(SETTINGS_PATH), "--db", str(db_path), "--app", str(fake_app)])

            self.assertEqual(rc, 0)
            mock_start.assert_called_once_with(fake_app)
            rows = mod.read_current_settings(db_path, ["LangCode"])
            self.assertEqual(rows["LangCode"], "ja_JP")

    def test_find_default_app_path_windows_winget_portable(self) -> None:
        mod = load_configure_wox_module()
        with tempfile.TemporaryDirectory() as tmp:
            local_app_data = Path(tmp) / "Local"
            link_exe = (
                local_app_data
                / "Microsoft"
                / "WinGet"
                / "Links"
                / "wox-windows-amd64.exe"
            )
            link_exe.parent.mkdir(parents=True)
            link_exe.write_bytes(b"")

            with (
                mock.patch.object(mod.sys, "platform", "win32"),
                mock.patch.dict(
                    mod.os.environ,
                    {"LOCALAPPDATA": str(local_app_data), "ProgramFiles": ""},
                    clear=False,
                ),
                mock.patch.object(mod.shutil, "which", return_value=None),
            ):
                self.assertEqual(mod.find_default_app_path(), link_exe)

    def test_macos_process_detection_and_stop_match_lowercase_wox(self) -> None:
        mod = load_configure_wox_module()
        with (
            mock.patch.object(mod.sys, "platform", "darwin"),
            mock.patch.object(
                mod.subprocess,
                "run",
                return_value=subprocess.CompletedProcess(["pgrep", "-ix", "wox"], 0),
            ) as mock_run,
        ):
            self.assertTrue(mod.is_wox_running())
            mock_run.assert_called_once_with(
                ["pgrep", "-ix", "wox"], check=False, capture_output=True, timeout=5
            )

        with (
            mock.patch.object(mod.sys, "platform", "darwin"),
            mock.patch.object(mod, "is_wox_running", side_effect=[True, False]),
            mock.patch.object(mod.time, "monotonic", side_effect=[0.0, 10.0, 10.0, 10.5]),
            mock.patch.object(mod.time, "sleep"),
            mock.patch.object(mod.subprocess, "run") as mock_run,
        ):
            mod.stop_wox()
            self.assertEqual(
                [call.args[0] for call in mock_run.call_args_list],
                [
                    ["osascript", "-e", 'quit app "Wox"'],
                    ["pkill", "-ix", "wox"],
                ],
            )


if __name__ == "__main__":
    unittest.main()
