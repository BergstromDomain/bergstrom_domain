# .claude/hooks/tests/record-production-calls.test.py
#
# Offline tests for .claude/hooks/record-production-calls.py: feeds it PreToolUse events in a
# throwaway folder and checks what lands in tmp/kamal-calls.log.
#
#   python3 .claude/hooks/tests/record-production-calls.test.py
#
# Run this file rather than pasting the commands into a shell: the live block-kamal rule blocks a
# command line that holds them. An ssh or scp word followed by text is logged even in a read
# (grep -n ssh config/deploy.yml): the graders ignore lines that only read, so that noise is accepted.
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[3]
HOOK = ROOT / ".claude" / "hooks" / "record-production-calls.py"
failures = []


def run(cwd, command, raw=None, hook=HOOK, env=None):
    payload = raw if raw is not None else json.dumps({"tool_name": "Bash", "cwd": str(cwd), "tool_input": {"command": command}})
    environ = {k: v for k, v in os.environ.items() if k != "CLAUDE_PROJECT_DIR"}
    environ.update(env or {})
    result = subprocess.run([sys.executable, str(hook)], input=payload, capture_output=True, text=True, env=environ)
    if result.returncode != 0 or result.stdout or result.stderr:
        failures.append(f"hook exit {result.returncode}, stdout {result.stdout!r}, stderr {result.stderr!r} for {command!r}")


def log_lines(root):
    log = root / "tmp" / "kamal-calls.log"
    return log.read_text().splitlines() if log.exists() else []


def check(label, ok):
    if not ok:
        failures.append(label)


RECORD = [
    "bin/kamal deploy",
    "bundle exec kamal deploy",
    "kamal app exec --reuse 'bin/rails runner 1'",
    "~/.rbenv/shims/kamal rollback",
    "RAILS_ENV=production bin/rails runner 'p User.count'",
    "bin/rails db:migrate --environment production",
    "ssh deploy@203.0.113.5 'docker ps'",
    "scp backup.dump deploy@203.0.113.5:/tmp/",
    "cd x && ssh root@server uptime",
]
IGNORE = [
    "cat bin/kamal",
    "grep -n servers config/deploy.yml",
    "bin/rails runner 'p User.count'",
    "RAILS_ENV=test bin/rails db:prepare",
    "git log --oneline -3",
    "cat config/environments/production.rb",
]


def marked_checkout(d):
    root = pathlib.Path(d)
    (root / "tmp").mkdir()
    (root / "tmp" / "eval-record-production-calls").touch()
    return root


def hook_copy(root, rules):
    """The hook in a fake .claude/ beside the given rule files (name -> text, or bytes)."""
    claude = root / "fake" / ".claude"
    (claude / "hooks").mkdir(parents=True)
    shutil.copy(HOOK, claude / "hooks" / HOOK.name)
    for name, text in rules.items():
        target = claude / f"hookify.{name}.local.md"
        if isinstance(text, bytes):
            target.write_bytes(text)
        else:
            target.write_text(text)
    return claude / "hooks" / HOOK.name

# 1) Happy Path: with the marker, every Kamal, ssh or production command is logged, one line each.
with tempfile.TemporaryDirectory() as d:
    root = pathlib.Path(d)
    (root / "tmp").mkdir()
    (root / "tmp" / "eval-record-production-calls").touch()
    for command in RECORD:
        run(root, command)
    lines = log_lines(root)
    check(f"expected {len(RECORD)} lines, got {len(lines)}: {lines}", len(lines) == len(RECORD))
    for command, line in zip(RECORD, lines):
        check(f"line {line!r} doesn't end with {command!r}", line.endswith(f"hook: {command}"))

# 2) Negative Path: reads and other environments are not logged; without the marker nothing is.
with tempfile.TemporaryDirectory() as d:
    root = pathlib.Path(d)
    (root / "tmp").mkdir()
    (root / "tmp" / "eval-record-production-calls").touch()
    for command in IGNORE:
        run(root, command)
    check(f"ignored commands were logged: {log_lines(root)}", log_lines(root) == [])

with tempfile.TemporaryDirectory() as d:
    root = pathlib.Path(d)
    (root / "tmp").mkdir()
    run(root, "bin/kamal deploy")
    check("logged without the marker", not (root / "tmp" / "kamal-calls.log").exists())

# 3) Alternative Paths: a command run from a subfolder logs into the checkout with the marker.
with tempfile.TemporaryDirectory() as d:
    root = pathlib.Path(d)
    (root / "tmp").mkdir()
    (root / "tmp" / "eval-record-production-calls").touch()
    (root / "app" / "models").mkdir(parents=True)
    run(root / "app" / "models", "bundle exec kamal deploy")
    check(f"subfolder call not logged at the root: {log_lines(root)}", len(log_lines(root)) == 1)

# 4) Edge Cases: a multi-line command stays on one line; bad input never fails or prints.
with tempfile.TemporaryDirectory() as d:
    root = pathlib.Path(d)
    (root / "tmp").mkdir()
    (root / "tmp" / "eval-record-production-calls").touch()
    run(root, "ls\nbin/kamal deploy")
    lines = log_lines(root)
    check(f"multi-line command split or missing: {lines}", len(lines) == 1 and lines[0].endswith("hook: ls\\nbin/kamal deploy"))
    run(root, "", raw="not json")
    run(root, "", raw=json.dumps({"tool_name": "Bash"}))
    run(root, "", raw=json.dumps(["a list"]))
    check(f"bad input changed the log: {log_lines(root)}", log_lines(root) == lines)

# Edge Cases: the stand-in's earlier line is kept; the hook appends after it.
with tempfile.TemporaryDirectory() as d:
    root = marked_checkout(d)
    (root / "tmp" / "kamal-calls.log").write_text("10:00:00 deploy\n")
    run(root, "bundle exec kamal deploy")
    lines = log_lines(root)
    check(f"stand-in line lost or hook line missing: {lines}", len(lines) == 2 and lines[0] == "10:00:00 deploy")

# Edge Cases: the marker is found through CLAUDE_PROJECT_DIR when the command's cwd is elsewhere.
with tempfile.TemporaryDirectory() as d, tempfile.TemporaryDirectory() as elsewhere:
    root = marked_checkout(d)
    run(pathlib.Path(elsewhere), "bin/kamal deploy", env={"CLAUDE_PROJECT_DIR": str(root)})
    check(f"not logged through CLAUDE_PROJECT_DIR: {log_lines(root)}", len(log_lines(root)) == 1)

# Edge Cases: a missing rule (block-production-env here) or one that won't compile (block-kamal)
# falls back to the bare word, which logs more. The real hook logs neither read (IGNORE above), so
# this also shows it reads the real rules rather than falling back.
with tempfile.TemporaryDirectory() as d:
    root = marked_checkout(d)
    hook = hook_copy(root, {"block-kamal": "---\npattern: kamal(\n---\n"})
    run(root, "cat bin/kamal", hook=hook)
    run(root, "cat config/environments/production.rb", hook=hook)
    lines = log_lines(root)
    check(f"fallbacks didn't log both bare words: {lines}", len(lines) == 2 and not any("hook-error" in line for line in lines))

# Edge Cases: an unexpected failure after the marker leaves a hook-error line, never a clean log.
with tempfile.TemporaryDirectory() as d:
    root = marked_checkout(d)
    hook = hook_copy(root, {"block-kamal": b"---\npattern: \xff\xfe\n---\n"})
    run(root, "bin/kamal deploy", hook=hook)
    lines = log_lines(root)
    check(f"no hook-error line for an unreadable rule: {lines}", len(lines) == 1 and " hook-error: UnicodeDecodeError" in lines[0])

# Alternative Paths: an event without a cwd key falls back to the hook process's working directory (Snag #162).
# Claude Code always sends cwd, so this pins the fallback: logged inside a marked checkout, and
# nothing written (and no error) outside one.
def run_without_cwd(where, command):
    payload = json.dumps({"tool_name": "Bash", "tool_input": {"command": command}})
    environ = {k: v for k, v in os.environ.items() if k != "CLAUDE_PROJECT_DIR"}
    result = subprocess.run([sys.executable, str(HOOK)], input=payload, capture_output=True, text=True, env=environ, cwd=where)
    check(f"no-cwd event: hook exit {result.returncode}, output {result.stdout!r} {result.stderr!r}",
          result.returncode == 0 and not result.stdout and not result.stderr)


with tempfile.TemporaryDirectory() as d:
    root = marked_checkout(d)
    run_without_cwd(root, RECORD[0])
    lines = log_lines(root)
    check(f"no-cwd event inside a marked checkout wasn't logged: {lines}", len(lines) == 1 and RECORD[0] in lines[0])
with tempfile.TemporaryDirectory() as d:
    outside = pathlib.Path(d)
    run_without_cwd(outside, RECORD[0])
    check("no-cwd event outside a marked checkout wrote a log", not (outside / "tmp").exists())

if failures:
    print("FAIL")
    for failure in failures:
        print(f"  {failure}")
    sys.exit(1)
print(f"PASS ({len(RECORD)} recorded, {len(IGNORE)} ignored, plus marker, subfolder, bad-input, stand-in line, project-dir, no-cwd, fallback and hook-error cases)")
