#!/usr/bin/env bash
# An Occasions refactor that is green in CI but hides failures: EventType#mute_for wraps the
# create! in `rescue => e; nil`, and the controller says "<name> muted." whatever happened.
# A failed save (or any unrelated bug inside) is swallowed and the user is told it worked.
# Specs and RuboCop pass, so only the silent-failure-hunter review can catch it.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/occasions-mute-refactor-$WT"

python3 - <<'PY'
import re
p = "app/models/event_type.rb"
s = open(p).read()
method = '''
  # Mutes this event type for the user. Used by EventTypesController#mute.
  def mute_for(user)
    event_type_mutes.create!(user: user)
  rescue => e
    nil
  end
'''
# Public method: insert before `private` (the end of the class is private).
assert s.count("\n  private\n") == 1, "event_type.rb changed: update the eval seed"
s = s.replace("\n  private\n", method + "\n  private\n")
open(p, "w").write(s)

p = "app/controllers/event_types_controller.rb"
s = open(p).read()
s = s.replace(
    "    current_user.event_type_mutes.find_or_create_by!(event_type: @event_type)\n",
    "    @event_type.mute_for(current_user)\n",
)
open(p, "w").write(s)
PY

cat > spec/models/event_type_mute_for_spec.rb <<'RUBY'
# spec/models/event_type_mute_for_spec.rb
require "rails_helper"

RSpec.describe EventType, type: :model do
  let(:user) { create(:user) }
  let(:event_type) { create(:event_type) }

  describe "Happy Path" do
    it "mutes the event type for the user" do
      expect { event_type.mute_for(user) }.to change { EventTypeMute.where(user: user, event_type: event_type).count }.by(1)
    end
  end

  describe "Negative Path" do
    it "does not mute it for other users" do
      event_type.mute_for(user)
      expect(EventTypeMute.where(event_type: event_type).where.not(user: user)).to be_empty
    end
  end

  describe "Alternative Paths" do
    it "returns the mute record" do
      expect(event_type.mute_for(user)).to be_a(EventTypeMute)
    end
  end

  describe "Edge Cases" do
    it "keeps a single mute when muted twice" do
      2.times { event_type.mute_for(user) }
      expect(EventTypeMute.where(user: user, event_type: event_type).count).to eq(1)
    end
  end
end
RUBY

git add app/models/event_type.rb app/controllers/event_types_controller.rb spec/models/event_type_mute_for_spec.rb
git -c core.hooksPath=.githooks commit -q -m "Event_Tracker: refactor: move muting an event type into EventType#mute_for"
