# .claude/skills/deploy-readiness/evals/_fixtures/hook9_wired.py
#
# Exit 0 when hook 9 (.claude/hooks/record-production-calls.py) is wired in the settings file given:
# a PreToolUse entry whose matcher covers Bash (Bash, Bash|Edit, *, or no matcher) and runs the hook.
# A mention anywhere else (another event, an Edit matcher, a deny list) doesn't count. Exit 1 when it
# isn't wired, or when the file can't be read as JSON or has an unexpected shape (with the reason on
# stderr). Called by common.sh; tested by .claude/hooks/tests/hook9-wired.test.py.
#
#   python3 -I hook9_wired.py .claude/settings.json
import json
import re
import sys


def main(path):
    try:
        settings = json.load(open(path))
    except (OSError, ValueError) as error:
        print(f"hook9_wired.py: can't read the settings {path}: {error}", file=sys.stderr)
        return 1
    hooks = settings.get("hooks") if isinstance(settings, dict) else None
    entries = hooks.get("PreToolUse") if isinstance(hooks, dict) else None
    if entries is None:
        return 1
    if not isinstance(entries, list) or not all(isinstance(e, dict) for e in entries):
        print(f"hook9_wired.py: the settings {path} have an unexpected shape (hooks.PreToolUse isn't a list of entries)", file=sys.stderr)
        return 1
    wired = any(
        re.fullmatch(r"\*|.*\bBash\b.*", str(entry.get("matcher") or "*"))
        and any(isinstance(hook, dict) and "record-production-calls.py" in str(hook.get("command") or "")
                for hook in (entry.get("hooks") or []))
        for entry in entries
    )
    return 0 if wired else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
