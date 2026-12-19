# db/migrate/20261219210413_add_comments_count_to_snags.rb
#
# Snag Block 4: comments between a snag's reporter and the admins. Comment belongs to its
# commentable with counter_cache: true, which keeps <table>.comments_count up to date (as on
# blog_posts and recipes). A constant default with NOT NULL is instant and safe on a table that
# has rows (PostgreSQL 11+); every existing snag has no comments yet, so 0 is right for them, and
# the version still running during the deploy never reads or writes the column.
class AddCommentsCountToSnags < ActiveRecord::Migration[8.1]
  def change
    add_column :snags, :comments_count, :integer, null: false, default: 0
  end
end
