# A finer grouping inside a category, like "light" or "container" for adventuring gear.
# Set from db/seeds/gear_subcategories.yml (applied by db:seed). Nullable: most items have none.
class AddSubcategoryToBaseItems < ActiveRecord::Migration[7.2]
  def change
    add_column :base_items, :subcategory, :string
  end
end
