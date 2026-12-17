# Renames library items imported with catalogue-style SRD names
# ("Bottle, Glass" -> "Glass Bottle"). New imports are named this way by BaseItemImporter.
# Saved items keep whatever name they were saved with.
class UseNaturalBaseItemNames < ActiveRecord::Migration[7.2]
  # A bare model, so this migration keeps working if BaseItem changes later
  class MigrationBaseItem < ActiveRecord::Base
    self.table_name = "base_items"
  end

  def up
    MigrationBaseItem.where("name LIKE ?", "%, %").find_each do |item|
      noun, describer = item.name.split(", ")
      next if describer.nil? || item.name.count(",") != 1

      item.update_columns(name: "#{describer} #{noun}")
    end
  end

  def down
    # The SRD's original names come back with a fresh import; nothing to undo here
  end
end
