#!/usr/bin/env python3
"""Exercise the real Godot project; reject script errors even on exit code zero."""
from pathlib import Path
import os
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
GODOT = os.environ.get("GODOT") or shutil.which("godot") or shutil.which("godot4")


def run(label, args, marker=None):
    print(f"\n=== {label} ===", flush=True)
    result = subprocess.run(
        [GODOT, "--headless", "--path", str(ROOT), *args],
        cwd=ROOT, capture_output=True, text=True, timeout=90,
    )
    output = result.stdout + result.stderr
    print(output, end="", flush=True)
    if result.returncode or any(x in output for x in ("SCRIPT ERROR", "ERROR:", "FAIL:", "instances were leaked")):
        raise RuntimeError(f"{label} failed (exit {result.returncode})")
    if marker and marker not in output:
        raise RuntimeError(f"{label}: completion marker missing: {marker}")


def main():
    if not GODOT:
        sys.exit("Godot 4 is required. Install godot or set GODOT=/path/to/godot.")
    run("Import", ["--import"])
    run("State + scene integration", ["--script", "res://tests/run_all.gd"], "ALL_TESTS checks=40 failures=0")
    run("Autopilot combat", ["--", "--auto", "--frames", "1800"], "RUN_COMPLETE frames=1800")
    print("\nVERIFIED: import, 40 checks, and 1800-frame combat smoke run.")


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, subprocess.TimeoutExpired) as exc:
        sys.exit(str(exc))
