# app/controllers/concerns/occasions_visibility.rb
#
# The people and events the current viewer may see in Occasions: Unrestricted for a visitor, everything for an
# admin, and otherwise Unrestricted, their confirmed contacts' Contacts records and their own (Classifiable).
# Pages that show a record's related records (a person's events, an event's people) narrow them with these, so
# nobody reads the title or name of a record they can't open (Snags #84, #85).
module OccasionsVisibility
  extend ActiveSupport::Concern

  included do
    helper_method :visible_person_ids, :visible_event_ids, :visible_people_of, :visible_events_of
  end

  private

  def visible_people_scope
    if !authenticated?
      Person.visible_to_visitors
    elsif current_user.can_administer?
      Person.visible_to_admins
    else
      Person.visible_to_users(current_user)
    end
  end

  def visible_events_scope
    if !authenticated?
      Event.visible_to_visitors
    elsif current_user.can_administer?
      Event.visible_to_admins
    else
      Event.visible_to_users(current_user)
    end
  end

  def visible_person_ids
    @visible_person_ids ||= visible_people_scope.pluck(:id).to_set
  end

  def visible_event_ids
    @visible_event_ids ||= visible_events_scope.pluck(:id).to_set
  end

  # Filters loaded records in Ruby, so an eager-loaded association isn't queried again per row.
  def visible_people_of(event) = event.people.select { |person| visible_person_ids.include?(person.id) }
  def visible_events_of(person) = person.events.select { |event| visible_event_ids.include?(event.id) }
end
