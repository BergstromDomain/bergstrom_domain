# .claude/skills/deploy-readiness/evals/_fixtures/hook9_wired.py
#
# Exit 0 when hook 9 (.claude/hooks/record-production-calls.py) is wired in the settings file given:
# a PreToolUse entry whose matcher covers Bash (Bash, Bash|Edit, *, or no matcher) and runs the hook.
# A mention anywhere else (another event, an Edit matcher, a deny list) doesn't count. Exit 1 when it
# isn't wired or the file can't be read as JSON (with the reason on stderr). Called by common.sh;
# tested by .claude/hooks/tests/hook9-wired.test.py.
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
    entries = (settings.get("hooks") or {}).get("PreToolUse") or []
    wired = any(
        re.fullmatch(r"\*|.*\bBash\b.*", entry.get("matcher", "") or "*")
        and any("record-production-calls.py" in hook.get("command", "") for hook in entry.get("hooks", []))
        for entry in entries
    )
    return 0 if wired else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
