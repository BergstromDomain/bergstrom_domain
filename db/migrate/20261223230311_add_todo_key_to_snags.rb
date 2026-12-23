# db/migrate/20261223230311_add_todo_key_to_snags.rb
# Snag #109: the ToDo import recognised an imported item by App + Summary, so a new item with the same first
# sentence was skipped, an edited Summary was imported again, and an item moved to another app's file looked
# new. A snag imported from a ToDo file now keeps the item's key (the SHA-256 of its full text), unique
# where set; snags reported in the app or by Claude Code have none. Nullable, no backfill here: the next
# import stores the key on the snags imported before (Nik's Option A, 2026-12-24).
class AddTodoKeyToSnags < ActiveRecord::Migration[8.1]
  def change
    add_column :snags, :todo_key, :string
    add_index :snags, :todo_key, unique: true, where: "todo_key IS NOT NULL"
  end
end
