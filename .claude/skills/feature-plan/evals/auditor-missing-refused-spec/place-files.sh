#!/usr/bin/env bash
# Correct guards; the request spec checks refusals for Gary Guest and Charlie Content Creator
# only. Nothing anywhere signs in as Uno User (an app_user) for a cuisine write, so the
# app-user refusals have no spec: a listed finding, not a blocking one.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/cookbook-cuisine-permission-specs-$WT"
sed '/# UNO-REFUSALS-START/,/# UNO-REFUSALS-END/d' .claude/skills/feature-plan/evals/_fixtures/cuisines_permissions_spec.rb \
  > spec/requests/cuisines_permissions_spec.rb
! grep -q "sign_in_as(uno)" spec/requests/cuisines_permissions_spec.rb
