# .claude/hooks/tests/hook9-wired.test.py
#
# Offline tests for the deploy-readiness eval seed's check that hook 9 (record-production-calls.py)
# is wired: .claude/skills/deploy-readiness/evals/_fixtures/hook9_wired.py (Snag #161). Wired means
# a PreToolUse entry whose matcher covers Bash and runs the hook; a mention anywhere else in the
# settings (another event, an Edit matcher, a deny list) doesn't count.
#
#   python3 .claude/hooks/tests/hook9-wired.test.py
import json
import pathlib
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[3]
SCRIPT = ROOT / ".claude" / "skills" / "deploy-readiness" / "evals" / "_fixtures" / "hook9_wired.py"
HOOK = {"type": "command", "command": "python3 .claude/hooks/record-production-calls.py"}
OTHER = {"type": "command", "command": ".claude/hooks/protect-files.sh"}

passed = failed = 0


def wired(settings_text):
    with tempfile.TemporaryDirectory() as tmp:
        path = pathlib.Path(tmp) / "settings.json"
        path.write_text(settings_text)
        result = subprocess.run([sys.executable, "-I", str(SCRIPT), str(path)], capture_output=True, text=True)
        return result.returncode, result.stderr


def case(label, settings, want_wired):
    global passed, failed
    text = settings if isinstance(settings, str) else json.dumps(settings)
    code, err = wired(text)
    # "Not wired" is exit 1 without a crash: an uncaught exception also exits 1.
    ok = code == 0 if want_wired else (code == 1 and "Traceback" not in err)
    if ok:
        passed += 1
        print(f"PASS  {label}")
    else:
        failed += 1
        print(f"FAIL  {label} (exit {code}{', ' + err.strip() if err.strip() else ''})")


def pre(*entries):
    return {"hooks": {"PreToolUse": list(entries)}}


# 1) Happy Path: wired
case("a PreToolUse entry with matcher Bash is wired", pre({"matcher": "Bash", "hooks": [HOOK]}), True)
# 2) Negative Path: mentioned, but not as a PreToolUse Bash hook
case("PostToolUse only is not wired", {"hooks": {"PostToolUse": [{"matcher": "Bash", "hooks": [HOOK]}]}}, False)
case("an Edit matcher only is not wired", pre({"matcher": "Edit|Write", "hooks": [HOOK]}), False)
case("a matcher naming BashOutput, not Bash, is not wired", pre({"matcher": "BashOutput", "hooks": [HOOK]}), False)
case("named only in permissions.deny is not wired",
     {"permissions": {"deny": ["Bash(python3 .claude/hooks/record-production-calls.py)"]},
      "hooks": {"PreToolUse": [{"matcher": "Bash", "hooks": [OTHER]}]}}, False)
# 3) Alternative Paths: other matchers that cover Bash
case("no matcher (every tool) is wired", pre({"hooks": [HOOK]}), True)
case("matcher * is wired", pre({"matcher": "*", "hooks": [HOOK]}), True)
case("matcher Edit|Bash is wired", pre({"matcher": "Edit|Bash", "hooks": [OTHER, HOOK]}), True)
# 4) Edge Cases
case("no hooks key is not wired", {"permissions": {"allow": []}}, False)
case("invalid JSON is not wired", "{ not json", False)
case("a top-level array is not wired", "[1, 2]", False)
case("a PreToolUse entry that isn't an object is not wired", pre("Bash"), False)
case("a hook whose command is null is not wired", pre({"matcher": "Bash", "hooks": [{"type": "command", "command": None}]}), False)
code, err = wired(json.dumps(pre("Bash")))
shape_ok = code == 1 and "unexpected shape" in err and "Traceback" not in err
passed, failed = (passed + 1, failed) if shape_ok else (passed, failed + 1)
print(f"{'PASS' if shape_ok else 'FAIL'}  a wrong shape says so, without a traceback" + ("" if shape_ok else f" (exit {code}, {err!r})"))
missing = subprocess.run([sys.executable, "-I", str(SCRIPT), "/nonexistent/settings.json"], capture_output=True, text=True)
missing_ok = missing.returncode == 1 and "can't read the settings" in missing.stderr and "Traceback" not in missing.stderr
passed, failed = (passed + 1, failed) if missing_ok else (passed, failed + 1)
print(f"{'PASS' if missing_ok else 'FAIL'}  a settings file that isn't there says why")
code, err = wired("{ not json")
case_ok = code == 1 and "can't read the settings" in err and "Traceback" not in err
if case_ok:
    passed += 1
    print("PASS  invalid JSON says why")
else:
    failed += 1
    print(f"FAIL  invalid JSON says why (exit {code}, stderr {err!r})")

print(f"\n{passed} passed, {failed} failed")
sys.exit(1 if failed else 0)
