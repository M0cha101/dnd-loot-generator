# Some library items (packs, potions, scrolls, plain supplies) make odd generated loot, so the
# generator skips any base item marked generatable: false. They still show up in Browse.
# Which items are skipped comes from db/seeds/non_generatable.yml (applied by db:seed).
class AddGeneratableToBaseItems < ActiveRecord::Migration[7.2]
  def change
    add_column :base_items, :generatable, :boolean, default: true, null: false
  end
end
