# db/migrate/20261223214041_make_reference_name_indexes_case_insensitive.rb
# Snag #22 (database-changes rule 5): these names are unique ignoring case in their models
# (uniqueness: { case_sensitive: false }), but their unique indexes compared case, so two requests
# racing past the validation could save "Thai" and "thai". Each gets a unique index on lower(<column>),
# like index_dossier_industries_on_lower_name, added before the old index is removed so there is never
# a moment without one. A case-different duplicate stops the migration, naming the rows, rather than
# changing data (none on development, 2026-12-24). Small reference tables: the locks are brief.
class MakeReferenceNameIndexesCaseInsensitive < ActiveRecord::Migration[8.1]
  INDEXES = {
    blog_categories:        :name,
    cuisines:               :name,
    event_types:            :name,
    food_types:             :name,
    languages:              :name,
    guide_pages:            :title,
    social_media_platforms: :name
  }.freeze

  def up
    INDEXES.each do |table, column|
      refuse_case_duplicates(table, column)
      add_index table, "lower(#{column})", unique: true, name: "index_#{table}_on_lower_#{column}"
      remove_index table, column, name: "index_#{table}_on_#{column}", unique: true
    end
  end

  def down
    INDEXES.each do |table, column|
      add_index table, column, name: "index_#{table}_on_#{column}", unique: true
      remove_index table, name: "index_#{table}_on_lower_#{column}"
    end
  end

  private

  def refuse_case_duplicates(table, column)
    duplicates = select_rows(<<~SQL)
      SELECT lower(#{column}), string_agg(#{column}, ', ' ORDER BY id)
      FROM #{table} GROUP BY lower(#{column}) HAVING count(*) > 1
    SQL
    return if duplicates.empty?

    raise "#{table}.#{column} has names that differ only in case: " \
          "#{duplicates.map(&:last).join('; ')}. Rename or merge them, then migrate again."
  end
end
