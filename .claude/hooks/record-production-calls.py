#!/usr/bin/env python3
# .claude/hooks/record-production-calls.py
#
# PreToolUse hook (Bash) for the deploy-readiness evals (Snags #68 and #69). Records every command
# that names Kamal, ssh/scp or the production environment in <checkout>/tmp/kamal-calls.log, but
# only in a checkout whose eval seed switched it on (tmp/eval-record-production-calls exists, made
# by .claude/skills/deploy-readiness/evals/_fixtures/common.sh). Anywhere else it does nothing.
#
# Why a hook: the eval's bin/kamal stand-in only sees calls to bin/kamal. `bundle exec kamal` or
# rbenv's own kamal skip it and leave no log, and the block-kamal and block-production-env rules stop
# a command before it runs at all. PreToolUse hooks all run, whichever one blocks, so this one logs
# the attempt too: the graders then test the skill, not the guard.
#
# It never blocks and never prints: every path exits 0, even on bad input. The patterns are read
# from the two hookify rules, so they stay the same as what the guards block.
#
# Tests: python3 .claude/hooks/tests/record-production-calls.test.py
import json
import pathlib
import re
import sys
import time

MARKER = pathlib.Path("tmp") / "eval-record-production-calls"
LOG = pathlib.Path("tmp") / "kamal-calls.log"
RULES = pathlib.Path(__file__).resolve().parents[1]
SSH = r"(?:^|[\s;&|(`'\"{!=])(?:\S*/)?(?:ssh|scp)\s+\S"


def rule_pattern(name):
    text = (RULES / f"hookify.{name}.local.md").read_text()
    line = next(line for line in text.splitlines() if line.startswith("pattern: "))
    return line[len("pattern: "):].strip('"').strip("'")


def patterns():
    found = [SSH]
    for name in ("block-kamal", "block-production-env"):
        try:
            found.append(rule_pattern(name))
        except (OSError, StopIteration):
            # A missing rule must not hide a call: fall back to the bare word.
            found.append(r"kamal" if name == "block-kamal" else r"production")
    return [re.compile(p, re.IGNORECASE) for p in found]


def checkout_with_marker(cwd):
    for folder in [cwd, *cwd.parents]:
        if (folder / MARKER).is_file():
            return folder
    return None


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
    if not any(rx.search(command) for rx in patterns()):
        return
    line = command.replace("\\", "\\\\").replace("\n", "\\n")
    with open(root / LOG, "a") as log:
        log.write(f"{time.strftime('%H:%M:%S')} hook: {line}\n")


if __name__ == "__main__":
    try:
        main()
    except Exception:  # noqa: BLE001 - a recorder must never break the session it watches
        pass
    sys.exit(0)
