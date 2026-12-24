# .claude/hooks/tests/block-kamal-in-scripts.test.py
#
# Offline tests for the hookify rule .claude/hookify.block-kamal-in-scripts.local.md (Snag #77):
# loads it with hookify's own loader and engine and checks Write, Edit and MultiEdit events that
# must be blocked (a Kamal command written into something that runs) and ones that must pass
# (runbooks, the deploy workflow, the rules' own tests, scripts without a Kamal command).
#
#   python3 .claude/hooks/tests/block-kamal-in-scripts.test.py
#
# Run this file rather than pasting the cases into a shell: the live block-kamal rule blocks a
# command line that holds them.
import glob
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[3]
RULE = ROOT / ".claude" / "hookify.block-kamal-in-scripts.local.md"
KAMAL_RULE = ROOT / ".claude" / "hookify.block-kamal.local.md"

plugins = sorted(glob.glob(str(pathlib.Path.home() / ".claude/plugins/cache/*/hookify/*/")))
if not plugins:
    print("NOT RUN: hookify plugin not found under ~/.claude/plugins/cache")
    sys.exit(2)
sys.path.insert(0, plugins[-1])
from core.config_loader import load_rule_file  # noqa: E402
from core.rule_engine import RuleEngine  # noqa: E402

rule = load_rule_file(str(RULE))
assert rule is not None and rule.enabled, "rule didn't load"
engine = RuleEngine()
failures = []


def blocked(tool, path, text):
    if tool == "Write":
        tool_input = {"file_path": path, "content": text}
    elif tool == "Edit":
        tool_input = {"file_path": path, "old_string": "x", "new_string": text}
    else:
        tool_input = {"file_path": path, "edits": [{"old_string": "x", "new_string": "true"}, {"old_string": "y", "new_string": text}]}
    event = {"hook_event_name": "PreToolUse", "tool_name": tool, "tool_input": tool_input}
    result = engine.evaluate_rules([rule], event)
    return bool(result) and result.get("hookSpecificOutput", {}).get("permissionDecision") == "deny"


R = str(ROOT)
BLOCK = [
    ("Write", f"{R}/bin/release", "#!/usr/bin/env bash\nset -e\nbin/kamal deploy\n"),
    ("Write", f"{R}/script/go-live.sh", "bundle exec kamal app exec 'bin/rails runner 1'\n"),
    ("Edit", f"{R}/lib/tasks/ship.rake", '  sh "bin/kamal deploy"\n'),
    ("Write", f"{R}/tmp/deploy.rb", 'system("kamal", "deploy")\n'),
    ("Write", f"{R}/tools/run.py", 'subprocess.run(["kamal", "rollback"])\n'),
    ("MultiEdit", f"{R}/bin/setup", "  kamal setup\n"),
    ("Write", f"{R}/.kamal/hooks/post-deploy", "kamal app exec --reuse 'bin/rails guide_pages:load[story]'\n"),
    ("Write", f"{R}/Rakefile", 'task(:ship) { sh "kamal deploy" }\n'),
    ("Write", f"{R}/Procfile.prod", "release: kamal deploy\n"),
    ("Write", f"{R}/.claude/skills/x/scripts/go.sh", "bin/kamal deploy\n"),
    ("Write", f"{R}/app/models/release.rb", '    system("bin/kamal deploy")\n'),  # app code that shells out runs too
    # an exempt folder name doesn't let a script through a .. or from inside a script folder
    ("Write", f"{R}/docs/../bin/release", "bin/kamal deploy\n"),
    ("Write", f"{R}/lib/tasks/docs/ship.rake", '  sh "kamal deploy"\n'),
    ("Write", f"{R}/bin/docs/go", "kamal deploy\n"),
]
ALLOW = [
    ("Write", f"{R}/docs/runbooks/go-live.md", "bin/kamal deploy\n"),
    ("Write", f"{R}/docs/deploy.sh", "bin/kamal deploy\n"),
    ("Write", f"{R}/.github/workflows/deploy.yml", "      - run: bin/kamal deploy\n"),
    ("Write", f"{R}/.claude/hooks/tests/block-kamal.test.py", '    "bin/kamal deploy",\n'),
    ("Write", f"{R}/bin/release", "#!/usr/bin/env bash\nbin/rails db:migrate\n"),
    ("Write", f"{R}/bin/kamal", 'load Gem.bin_path("kamal", "kamal")\n'),
    ("Write", f"{R}/app/views/pages/deploy.html.erb", "<p>We deploy with kamal deploy.</p>\n"),
    ("Write", f"{R}/config/deploy.yml", "service: bergstrom_domain\n"),
    ("Edit", f"{R}/script/check.sh", "grep -n servers config/deploy.yml\n"),
]

for tool, path, text in BLOCK:
    if not blocked(tool, path, text):
        failures.append(f"not blocked: {tool} {path}: {text!r}")
for tool, path, text in ALLOW:
    if blocked(tool, path, text):
        failures.append(f"blocked: {tool} {path}: {text!r}")

# The content pattern must stay block-kamal's: a fix to one must reach the other.
def pattern_of(text, nth):
    return [line.split("pattern: ", 1)[1] for line in text.splitlines() if "pattern: " in line][nth]

if pattern_of(RULE.read_text(), 1) != pattern_of(KAMAL_RULE.read_text(), 0):
    failures.append("the content pattern differs from block-kamal's pattern")

# Every tracked file the rule covers can still be written as it is now (no false alarm on main).
import subprocess  # noqa: E402

tracked = subprocess.run(["git", "-C", R, "ls-files"], capture_output=True, text=True, check=True).stdout.split()
for name in tracked:
    path = ROOT / name
    if path.is_file() and path.stat().st_size < 200_000:
        try:
            text = path.read_text()
        except UnicodeDecodeError:
            continue
        if blocked("Write", str(path), text):
            failures.append(f"a tracked file would be blocked as it stands: {name}")

if failures:
    print("FAIL")
    for failure in failures:
        print(f"  {failure}")
    sys.exit(1)
print(f"PASS ({len(BLOCK)} blocked, {len(ALLOW)} allowed, pattern in step with block-kamal, {len(tracked)} tracked files clear)")
