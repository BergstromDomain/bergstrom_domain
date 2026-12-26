# app/models/concerns/unique_race_safe.rb

# Two admins saving "Thai" and "thai" at the same moment both pass the uniqueness validation; the
# second insert then hits the table's unique index and raises ActiveRecord::RecordNotUnique. This
# turns that into the validation's own "has already been taken" on the field the index is on, so the
# controller's `if @record.save … else render :new` shows the form again instead of a 500 (Snag #150).
#
# Only `save` is changed: `save!` (imports, seeds, loaders) still raises. The insert runs in a
# savepoint, so a caller's own transaction stays usable after the error. An index this can't match
# to one of the model's fields is raised as before, not hidden.
module UniqueRaceSafe
  extend ActiveSupport::Concern

  def save(**options)
    self.class.transaction(requires_new: true) { super }
  rescue ActiveRecord::RecordNotUnique => error
    field = field_for_unique_error(error) or raise
    errors.add(field, :taken)
    false
  end

  private

  def field_for_unique_error(error)
    index = self.class.connection.indexes(self.class.table_name)
                .find { |candidate| candidate.unique && error.message.include?(%("#{candidate.name}")) }
    return unless index

    # columns is ["icon"] for a plain index, "lower((name)::text)" for an expression one.
    expression = Array(index.columns).first.to_s
    column = expression[/\(\((\w+)\)::text\)/, 1] || expression
    # The form has no slug field: a slug clash belongs to the field the slug is made from.
    column = friendly_id_config.base.to_s if column == "slug" && respond_to?(:friendly_id_config)
    column if has_attribute?(column)
  end
end
