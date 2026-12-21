# Generated items now get one effect instead of a quirk + history, so histories go away.
# Saved items were never linked to this table (their history text lives in items.description),
# so dropping it doesn't touch anyone's saved loot. The block lets the migration be rolled back.
class DropHistories < ActiveRecord::Migration[7.2]
  def change
    drop_table :histories do |t|
      t.string :text, null: false
      t.datetime :last_used_at
      t.timestamps
      t.references :theme, foreign_key: true
    end
  end
end
