# db/migrate/20261218231138_create_snags.rb
#
# Snag Block 1: a user's report of something wrong with the site (or a wish), seen only by its
# reporter and the admins. A new, empty table: no existing rows, so the NOT NULL columns with
# constant defaults are safe. The Description is ActionText (action_text_rich_texts), so it has
# no column here. Snags are never deleted, so there is no deleted_at, and a user who has
# reported snags can't be removed (on_delete: :restrict; Reject asks the admin to suspend them).
class CreateSnags < ActiveRecord::Migration[8.1]
  def change
    create_table :snags do |t|
      t.references :user, null: false, foreign_key: { on_delete: :restrict }
      t.string :summary, null: false
      t.string :app, null: false
      t.string :page_url
      t.string :kind, null: false, default: "bug"
      t.string :status, null: false, default: "new"
      t.string :priority, null: false, default: "medium"
      t.string :source, null: false, default: "user"
      t.string :fixed_in

      t.timestamps
    end

    add_index :snags, :status
    add_index :snags, :app
    add_index :snags, :priority
  end
end
