# .claude/hooks/tests/block-kamal.test.py
#
# Offline tests for the hookify rule .claude/hookify.block-kamal.local.md: reads its pattern from
# the rule file and checks it against commands that must be blocked (every way of running Kamal we
# know of) and commands that must pass (reading the binstub, deploy.yml, .kamal/).
#
#   python3 .claude/hooks/tests/block-kamal.test.py
#
# Hookify matches with Python's re.search, as here. Run this file rather than pasting the cases
# into a shell heredoc: the live rule blocks a heredoc that holds them.
import pathlib
import re
import sys

RULE = pathlib.Path(__file__).resolve().parents[2] / "hookify.block-kamal.local.md"
pattern = next(line[len("pattern: "):] for line in RULE.read_text().splitlines() if line.startswith("pattern: "))
rx = re.compile(pattern)

BLOCK = [
    "bin/kamal deploy",
    "kamal",
    "kamal app exec --reuse 'bin/rails runner 1'",
    "cd x && bin/kamal setup",
    "bundle exec kamal deploy",
    "FOO=1 ./bin/kamal rollback",
    "env X=1 kamal config",
    "(bin/kamal deploy)",
    "bash bin/kamal deploy",
    "echo ok | kamal",
    # forms round 1 of the review found the first pattern let through
    "timeout 600 bin/kamal deploy",
    "if true; then bin/kamal deploy; fi",
    "bash -c 'bin/kamal deploy'",
    'sh -c "kamal deploy"',
    " bin/kamal deploy",
    "ruby bin/kamal deploy",
    "eval bin/kamal deploy",
    "{ bin/kamal deploy; }",
    "! bin/kamal deploy",
    "sudo -E kamal deploy",
    "env -i kamal deploy",
    "nice -n 5 kamal deploy",
    "bundle exec --gemfile=Gemfile kamal deploy",
    "bundle exec ruby bin/kamal deploy",
    "FOO='a b' kamal deploy",
    '"bin/kamal" deploy',
    "watch bin/kamal app logs",
    "bin/kamal -d staging deploy",
    "ls\nbin/kamal deploy",
]
ALLOW = [
    "cat bin/kamal",
    "sed -n 1,5p bin/kamal",
    "grep -n kamal config/deploy.yml",
    "git diff -- bin/kamal",
    "git show HEAD -- bin/kamal",
    "ls .kamal/hooks",
    "command -v kamal",
    "cat .claude/hookify.block-kamal.local.md",
    "python3 .claude/hooks/tests/block-kamal.test.py",
    "git commit -m 'kamal docs'",
]

failures = 0
for cmd in BLOCK:
    if not rx.search(cmd):
        failures += 1
        print(f"FAIL (not blocked): {cmd!r}")
for cmd in ALLOW:
    if rx.search(cmd):
        failures += 1
        print(f"FAIL (blocked): {cmd!r}")
total = len(BLOCK) + len(ALLOW)
print(f"{total - failures}/{total} passed")
sys.exit(1 if failures else 0)
