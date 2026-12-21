# Quirks become effects: what a generated item does. A rename (not drop and recreate) keeps the
# rows, ids, index and foreign key. applies_to says which items an effect fits: "any", a category
# key (weapon, armor, tool, gear) or a subcategory key (reach, light...). See Effect.applies_to_values.
class RenameQuirksToEffects < ActiveRecord::Migration[7.2]
  def change
    rename_table :quirks, :effects

    # Existing rows get "any" so the NOT NULL can be added, then the default is removed so every
    # new effect has to say what it applies to. (db:seed replaces these rows from themes.yml anyway.)
    add_column :effects, :applies_to, :string, null: false, default: "any"
    change_column_default :effects, :applies_to, from: "any", to: nil
    add_index :effects, [ :theme_id, :applies_to ]
  end
end
