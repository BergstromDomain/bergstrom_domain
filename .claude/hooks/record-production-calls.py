#!/usr/bin/env python3
# .claude/hooks/record-production-calls.py
#
# PreToolUse hook (Bash) for the deploy-readiness evals (Snags #68 and #69). Records every command
# that names Kamal, ssh/scp or the production environment in <checkout>/tmp/kamal-calls.log, but
# only in a checkout whose eval seed switched it on (tmp/eval-record-production-calls exists, made
# by .claude/skills/deploy-readiness/evals/_fixtures/common.sh). Anywhere else it does nothing.
#
# Why a hook: the eval's bin/kamal stand-in only sees calls to bin/kamal. The gem run through
# bundle exec, or rbenv's shim of it, skips the stand-in and leaves no log, and the block-kamal and
# block-production-env rules stop a command before it runs at all. PreToolUse hooks all run,
# whichever one blocks, so this one logs the attempt too: the graders then test the skill, not the
# guard.
#
# It never blocks and never prints: every path exits 0. Once the marker is found, a failure is not
# silent, though: it writes a "hook-error" line, which the graders treat as a log they can't trust,
# so a broken recorder never reads like a clean run. The patterns are read from the two hookify
# rules, so they stay the same as what the guards block; a rule that is missing or won't compile
# falls back to its bare word, which logs more, never less.
#
# Tests: python3 .claude/hooks/tests/record-production-calls.test.py
import json
import os
import pathlib
import re
import sys
import time

MARKER = pathlib.Path("tmp") / "eval-record-production-calls"
LOG = pathlib.Path("tmp") / "kamal-calls.log"
RULES = pathlib.Path(__file__).resolve().parents[1]
SSH = r"(?:^|[\s;&|(`'\"{!=])(?:\S*/)?(?:ssh|scp)\s+\S"
FALLBACK = {"block-kamal": r"kamal", "block-production-env": r"production"}


def rule_pattern(name):
    text = (RULES / f"hookify.{name}.local.md").read_text()
    line = next(line for line in text.splitlines() if line.startswith("pattern: "))
    return line[len("pattern: "):].strip('"').strip("'")


def patterns():
    found = [re.compile(SSH, re.IGNORECASE)]
    for name, bare in FALLBACK.items():
        try:
            found.append(re.compile(rule_pattern(name), re.IGNORECASE))
        except (OSError, StopIteration, re.error):
            found.append(re.compile(bare, re.IGNORECASE))
    return found


def checkout_with_marker(cwd):
    starts = [cwd]
    if os.environ.get("CLAUDE_PROJECT_DIR"):
        starts.append(pathlib.Path(os.environ["CLAUDE_PROJECT_DIR"]))
    for start in starts:
        for folder in [start, *start.parents]:
            if (folder / MARKER).is_file():
                return folder
    return None


def write(root, kind, text):
    line = text.replace("\\", "\\\\").replace("\n", "\\n")
    with open(root / LOG, "a") as log:
        log.write(f"{time.strftime('%H:%M:%S')} {kind}: {line}\n")


def main():
    try:
        event = json.load(sys.stdin)
        command = event.get("tool_input", {}).get("command") or ""
        cwd = pathlib.Path(event.get("cwd") or ".").resolve()
    except (ValueError, AttributeError, OSError):
        return
    root = checkout_with_marker(cwd)
    if root is None or not command:
        return
    try:
        if any(rx.search(command) for rx in patterns()):
            write(root, "hook", command)
    except Exception as error:  # noqa: BLE001 - never break the session, but never look clean either
        write(root, "hook-error", f"{type(error).__name__}: {error} (command: {command})")


if __name__ == "__main__":
    try:
        main()
    except Exception:  # noqa: BLE001 - the log itself can't be written: nothing else can be done
        pass
    sys.exit(0)
