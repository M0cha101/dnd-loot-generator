# API data -> base_items table
# 


class BaseItemImporter
  CATEGORIES = %w[weapons armor shields adventuring-gear tools arcane-foci druidic-foci holy-symbols].freeze

  def call
    client = SrdClient.new
    CATEGORIES.each do |category|
      items = client.equipment_in(category)
      items.each do |item|
        BaseItem.find_or_create_by!(srd_index: item['index']) do |base_item|
          base_item.name = item['name']
          base_item.category = category
        end
      end
    end
  end
end