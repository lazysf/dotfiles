#!/usr/bin/env python3
"""Apply declarative Wox settings to ~/.wox/wox-user/wox.db on macOS and Windows.

Exits 0 when settings are applied, already up to date, or skipped because Wox
is not installed / --no-launch-for-init was passed. Exits non-zero when initial
DB creation times out, Wox fails to stop, input is invalid, or SQLite fails.
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import sqlite3
import subprocess
import sys
import time
from pathlib import Path
from typing import Any, Literal

DEFAULT_DB_PATH = Path.home() / ".wox" / "wox-user" / "wox.db"
MACOS_APP_PATH = Path("/Applications/Wox.app")
WINDOWS_PROCESS_NAMES = ("wox.exe", "wox-ui.exe", "wox-windows-amd64.exe")

DbReadyStatus = Literal["ready", "skipped", "timed_out"]


def serialize_value(value: Any) -> str:
    # Check bool before int because bool is a subclass of int in Python.
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, float)):
        return str(value)
    if isinstance(value, str):
        return value
    if isinstance(value, (list, dict)):
        return json.dumps(value, ensure_ascii=False, separators=(",", ":"))
    raise TypeError(f"Unsupported Wox setting value type: {type(value).__name__}")


def load_desired_settings(settings_path: Path) -> dict[str, str]:
    raw = json.loads(settings_path.read_text(encoding="utf-8"))
    if not isinstance(raw, dict):
        raise ValueError("wox-settings.json: top-level JSON value must be an object")
    return {str(key): serialize_value(val) for key, val in raw.items()}


def sqlite_readonly_uri(db_path: Path) -> str:
    return f"{db_path.resolve().as_uri()}?mode=ro"


def find_default_app_path() -> Path | None:
    if sys.platform == "darwin":
        return MACOS_APP_PATH if MACOS_APP_PATH.exists() else None
    if sys.platform == "win32":
        local_app_data = os.environ.get("LOCALAPPDATA", "")
        program_files = os.environ.get("ProgramFiles", "")
        candidates: list[Path] = []
        if local_app_data:
            base = Path(local_app_data)
            candidates.extend(
                [
                    base / "Wox" / "Wox.exe",
                    base / "Wox" / "wox.exe",
                    base / "Programs" / "Wox" / "Wox.exe",
                    base / "Programs" / "Wox" / "wox.exe",
                    base / "Microsoft" / "WinGet" / "Links" / "wox.exe",
                    base / "Microsoft" / "WinGet" / "Links" / "wox-windows-amd64.exe",
                ]
            )
            wox_dir = base / "Wox"
            if wox_dir.is_dir():
                for child in sorted(wox_dir.glob("app-*"), reverse=True):
                    candidates.append(child / "Wox.exe")
        if program_files:
            pf = Path(program_files)
            candidates.extend([pf / "Wox" / "Wox.exe", pf / "Wox" / "wox.exe"])
        for candidate in candidates:
            if candidate.is_file():
                return candidate
        for cmd in ("wox", "wox-windows-amd64"):
            which_path = shutil.which(cmd)
            if which_path:
                return Path(which_path)
        return None
    return None


def has_wox_settings_table(db_path: Path) -> bool:
    if not db_path.is_file():
        return False
    try:
        conn = sqlite3.connect(sqlite_readonly_uri(db_path), uri=True, timeout=5.0)
    except sqlite3.Error:
        return False
    try:
        row = conn.execute(
            "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'wox_settings'"
        ).fetchone()
        return row is not None
    except sqlite3.Error:
        return False
    finally:
        conn.close()


def is_wox_running() -> bool:
    if sys.platform == "darwin":
        # Wox.app's CFBundleExecutable is lowercase "wox"; match case-insensitively with exact name.
        result = subprocess.run(["pgrep", "-ix", "wox"], check=False, capture_output=True, timeout=5)
        return result.returncode == 0
    if sys.platform == "win32":
        for name in WINDOWS_PROCESS_NAMES:
            # Keep stdout as raw bytes to avoid locale/CP932 decode failures under PYTHONUTF8=1.
            result = subprocess.run(
                ["tasklist", "/FI", f"IMAGENAME eq {name}", "/NH"],
                check=False,
                capture_output=True,
                timeout=5,
            )
            if name.lower().encode("ascii") in result.stdout.lower():
                return True
        return False
    return False


def start_wox(app_path: Path) -> None:
    if sys.platform == "darwin":
        subprocess.run(["open", "-a", str(app_path)], check=True, timeout=10)
        return
    if sys.platform == "win32":
        creationflags = getattr(subprocess, "DETACHED_PROCESS", 0) | getattr(
            subprocess, "CREATE_NEW_PROCESS_GROUP", 0
        )
        subprocess.Popen([str(app_path)], creationflags=creationflags, close_fds=True)
        return
    raise RuntimeError(f"Unsupported platform for launching Wox: {sys.platform}")


def stop_wox() -> None:
    if not is_wox_running():
        return
    if sys.platform == "darwin":
        subprocess.run(["osascript", "-e", 'quit app "Wox"'], check=False, capture_output=True, timeout=5)
        deadline = time.monotonic() + 5.0
        while time.monotonic() < deadline:
            if not is_wox_running():
                return
            time.sleep(0.25)
        subprocess.run(["pkill", "-ix", "wox"], check=False, capture_output=True, timeout=5)
        deadline = time.monotonic() + 3.0
        while time.monotonic() < deadline:
            if not is_wox_running():
                return
            time.sleep(0.25)
    elif sys.platform == "win32":
        for name in WINDOWS_PROCESS_NAMES:
            subprocess.run(["taskkill", "/IM", name, "/F"], check=False, capture_output=True, timeout=5)
        deadline = time.monotonic() + 5.0
        while time.monotonic() < deadline:
            if not is_wox_running():
                return
            time.sleep(0.25)

    if is_wox_running():
        raise RuntimeError("Timed out waiting for Wox to exit before updating wox.db.")


def ensure_db_ready(
    db_path: Path, app_path: Path | None, launch_for_init: bool, wait_seconds: float
) -> tuple[DbReadyStatus, bool]:
    if has_wox_settings_table(db_path):
        return "ready", False

    if not launch_for_init:
        print(f"Skipping Wox configuration: {db_path} does not exist yet.")
        return "skipped", False

    if app_path is None or not app_path.exists():
        print("Skipping Wox configuration: Wox is not installed.")
        return "skipped", False

    print("Wox DB not found; launching Wox to initialize wox.db...")
    start_wox(app_path)
    deadline = time.monotonic() + wait_seconds
    while time.monotonic() < deadline:
        if has_wox_settings_table(db_path):
            return "ready", True
        time.sleep(0.5)

    print(
        f"Error: timed out waiting for {db_path}. "
        "Launch Wox once manually and re-run chezmoi apply.",
        file=sys.stderr,
    )
    return "timed_out", True


def read_current_settings(db_path: Path, keys: list[str]) -> dict[str, str]:
    if not keys:
        return {}
    conn = sqlite3.connect(sqlite_readonly_uri(db_path), uri=True, timeout=5.0)
    try:
        placeholders = ",".join("?" for _ in keys)
        rows = conn.execute(
            f"SELECT key, value FROM wox_settings WHERE key IN ({placeholders})",
            keys,
        ).fetchall()
        return {str(k): str(v) for k, v in rows}
    finally:
        conn.close()


def upsert_settings(db_path: Path, desired: dict[str, str]) -> None:
    conn = sqlite3.connect(str(db_path), timeout=5.0)
    try:
        with conn:
            conn.executemany(
                "INSERT INTO wox_settings (key, value) VALUES (?, ?) "
                "ON CONFLICT(key) DO UPDATE SET value = excluded.value",
                list(desired.items()),
            )
    finally:
        conn.close()


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Apply Wox settings to wox.db.")
    parser.add_argument("settings_path", type=Path, help="Path to wox-settings.json")
    parser.add_argument("--db", type=Path, default=DEFAULT_DB_PATH, help="Path to wox.db")
    parser.add_argument("--app", type=Path, default=None, help="Path to Wox app/executable")
    parser.add_argument("--wait-seconds", type=float, default=15.0, help="Seconds to wait for initial DB")
    parser.add_argument("--no-restart", action="store_true", help="Do not stop or relaunch Wox")
    parser.add_argument(
        "--no-launch-for-init",
        action="store_true",
        help="Do not launch Wox when wox.db is missing",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(sys.argv[1:] if argv is None else argv)
    desired = load_desired_settings(args.settings_path)
    app_path = args.app if args.app is not None else find_default_app_path()

    status, launched_for_init = ensure_db_ready(
        args.db,
        app_path,
        launch_for_init=not args.no_launch_for_init,
        wait_seconds=args.wait_seconds,
    )
    if status == "skipped":
        return 0
    if status == "timed_out":
        return 1

    current = read_current_settings(args.db, list(desired.keys()))
    changed = {k: v for k, v in desired.items() if current.get(k) != v}
    if not changed:
        print("Wox settings are already up to date.")
        return 0

    was_running = False if args.no_restart else (launched_for_init or is_wox_running())
    if was_running and not args.no_restart:
        stop_wox()
        # Re-read after shutdown so values flushed by Wox on exit are overwritten too.
        current = read_current_settings(args.db, list(desired.keys()))
        changed = {k: v for k, v in desired.items() if current.get(k) != v}

    if changed:
        upsert_settings(args.db, changed)
        print(f"Updated {len(changed)} Wox setting(s): {', '.join(sorted(changed))}")

    if was_running and not args.no_restart and app_path is not None:
        start_wox(app_path)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
