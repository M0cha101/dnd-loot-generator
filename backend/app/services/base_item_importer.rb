# API data -> base_items table
#
#   BaseItemImporter.new.call

class BaseItemImporter
  CATEGORIES = %w[weapons armor shields adventuring-gear tools arcane-foci druidic-foci holy-symbols].freeze

  # The SRD lists some items catalogue-style, noun first: "Bottle, Glass", "Lantern, Hooded".
  # Flip those to how people say them: "Glass Bottle", "Hooded Lantern".
  # Names without exactly one ", " are left as they are.
  def self.natural_name(name)
    noun, describer = name.split(", ")
    return name if describer.nil? || name.count(",") != 1

    "#{describer} #{noun}"
  end

  def call
    client = SrdClient.new
    CATEGORIES.each do |category|
      items = client.equipment_in(category)
      items.each do |item|
        BaseItem.find_or_create_by!(srd_index: item['index']) do |base_item|
          base_item.name = self.class.natural_name(item['name'])
          base_item.category = category
        end
      end
    end
  end
end
