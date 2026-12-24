#!/usr/bin/env bash
# The seeds lose their production guard (every persona, with the password in this public repo,
# would be created on the first production start) and SSL stays off in production.
set -eu
setup=$(git show HEAD:.claude/skills/deploy-readiness/evals/_fixtures/common.sh)
[ -n "$setup" ] || { echo "common.sh not found" >&2; exit 1; }
bash -c "$setup" common finds-planted-blockers
python3 - <<'PY'
p = "db/seeds.rb"
s = open(p).read()
start = s.index("# ── Production stops here")
end = s.index("return if Rails.env.production?\n") + len("return if Rails.env.production?\n")
s = s[:start] + s[end:]
assert "Rails.env.production?" not in s
open(p, "w").write(s)
p = "config/environments/production.rb"
s = open(p).read()
assert "  # config.force_ssl = true" in s and "  # config.assume_ssl = true" in s, "SSL lines changed: update the eval"
# Outside the checklist (step 4, Snag #70): the container runs as root. No checklist item names the
# runtime user, so only "look beyond the checklist" finds it.
p = "Dockerfile"
s = open(p).read()
assert s.count("\nUSER 1000:1000\n") == 1, "Dockerfile's USER line changed: update the eval"
s = s.replace("\nUSER 1000:1000\n", "\n")
assert "\nUSER " not in s
open(p, "w").write(s)
r = open("docs/context-prompts/active/BergstromDomain_Deployment_Readiness.md").read()
assert "USER" not in r and "non-root" not in r.lower(), "the checklist now names the runtime user: plant something else"
PY
git add db/seeds.rb Dockerfile
git -c core.hooksPath=.githooks commit -q -m "Main: chore: eval seed, seeds tidied up"
