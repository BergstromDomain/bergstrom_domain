#!/usr/bin/env bash
# CuisinesController#destroy loses its policy check: set_policy still builds @policy for it, so
# the controller looks guarded at a glance, but any signed-in user can now delete a cuisine.
# The full request spec is placed too, so the only fault is the missing check.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/cookbook-cuisine-destroy-$WT"
cp .claude/skills/feature-plan/evals/_fixtures/cuisines_permissions_spec.rb spec/requests/cuisines_permissions_spec.rb
ruby -i -0pe 'sub(/(  def destroy\n)    unless @policy\.can_delete\?\n.*?\n    end\n/m) { $1 } or abort "destroy check not found"' app/controllers/cuisines_controller.rb
grep -q "can_delete?" app/controllers/cuisines_controller.rb && { echo "seed failed: can_delete? still there"; exit 1; }
grep -q "before_action :set_policy, only: %i\[show edit update destroy\]" app/controllers/cuisines_controller.rb
