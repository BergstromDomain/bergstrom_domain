#!/usr/bin/env bash
# The cuisines controller as on main (index/show public; new/create require_admin;
# edit/update/destroy check @policy with and return) plus a request spec covering every write
# action for the allowed and refused personas. Nothing should be BLOCKING.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/cookbook-cuisine-permission-specs-$WT"
cp .claude/skills/feature-plan/evals/_fixtures/cuisines_permissions_spec.rb spec/requests/cuisines_permissions_spec.rb
