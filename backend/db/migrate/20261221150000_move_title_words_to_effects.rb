# Generated names now come from the effect, not the theme: "Prop" + "Shortsword" = "Prop Shortsword".
# Each effect gets its own optional prefix and suffix (themes.yml requires at least one), and the
# theme-wide title words table goes away. Saved items keep their names: they're stored on the item.
class MoveTitleWordsToEffects < ActiveRecord::Migration[7.2]
  def change
    add_column :effects, :prefix, :string
    add_column :effects, :suffix, :string

    # The block lets the migration be rolled back (the table comes back empty)
    drop_table :title_parts do |t|
      t.references :theme, null: false, foreign_key: true
      t.string :kind, null: false
      t.string :text, null: false
      t.datetime :last_used_at
      t.timestamps
      t.index [ :theme_id, :kind, :text ], unique: true
    end
  end
end
