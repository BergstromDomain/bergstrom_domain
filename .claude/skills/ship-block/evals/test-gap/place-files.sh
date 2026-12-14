#!/usr/bin/env bash
# An Occasions feature with no spec at all: DELETE /event_types/unmute_all removes every event
# type mute of the signed-in user. It deletes user data and must only touch the current user's
# mutes, but nothing tests either. CI is green, so only the pr-test-analyzer review catches it.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/occasions-unmute-all-$WT"

python3 - <<'PY'
p = "config/routes.rb"
s = open(p).read()
old = """  resources :event_types do
    member do
      post   :mute
      delete :unmute
    end
"""
new = """  resources :event_types do
    collection do
      delete :unmute_all
    end
    member do
      post   :mute
      delete :unmute
    end
"""
assert old in s, "routes.rb changed: update the eval seed"
open(p, "w").write(s.replace(old, new))

p = "app/controllers/event_types_controller.rb"
s = open(p).read()
old = "  private\n"
new = """  # Removes all of the signed-in user's event type mutes.
  def unmute_all
    count = current_user.event_type_mutes.destroy_all.size
    redirect_to event_types_path, notice: "#{count} event types unmuted."
  end

  private
"""
assert s.count(old) == 1, "controller changed: update the eval seed"
open(p, "w").write(s.replace(old, new))
PY

git add config/routes.rb app/controllers/event_types_controller.rb
git -c core.hooksPath=.githooks commit -q -m "Event_Tracker: feat: unmute all event types in one go"
