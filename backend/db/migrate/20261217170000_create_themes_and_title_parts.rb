# Themes tie a Classic item's title, quirk and history together, so they all match
# ("Weeping Lantern of Lost Hope" with a mournful quirk and history).
class CreateThemesAndTitleParts < ActiveRecord::Migration[7.2]
  def change
    create_table :themes do |t|
      t.string :name, null: false
      t.datetime :last_used_at # for least-recently-used picking, like quirks and histories
      t.timestamps
    end
    add_index :themes, :name, unique: true

    # Words added to an item's name: a prefix goes before it ("Weeping"),
    # a suffix after it ("of Lost Hope")
    create_table :title_parts do |t|
      t.references :theme, null: false, foreign_key: true
      t.string :kind, null: false # "prefix" or "suffix"
      t.string :text, null: false
      t.datetime :last_used_at
      t.timestamps
    end
    add_index :title_parts, [ :theme_id, :kind, :text ], unique: true

    add_reference :quirks, :theme, foreign_key: true # null for quirks from before themes
    add_reference :histories, :theme, foreign_key: true
  end
end
