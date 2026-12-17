# Classic (non-AI) loot: combines a random base item with a quirk and a history.
# Quirks and histories are taken least recently used first, so repeats are rare.
#
#   ClassicItemGenerator.new.call(count: 8)
#   # => [{ name: "Longsword", item_type: "weapons",
#   #       description: "Hums quietly at night. Spent a century at the bottom of a lake.",
#   #       source: "classic" }, ...]
class ClassicItemGenerator
  DEFAULT_COUNT = 8

  def call(count: DEFAULT_COUNT)
    base_items = BaseItem.order(Arel.sql("RANDOM()")).limit(count).to_a
    return [] if base_items.empty?

    quirks = Quirk.take_least_recently_used(base_items.size)
    histories = History.take_least_recently_used(base_items.size)

    base_items.each_with_index.map do |base_item, i|
      # If there are fewer quirks/histories than items, reuse them in order
      quirk = quirks[i % quirks.size] if quirks.any?
      history = histories[i % histories.size] if histories.any?

      {
        name: base_item.name,
        item_type: base_item.category,
        description: ItemDescription.build(quirk&.text, history&.text),
        source: "classic"
      }
    end
  end
end
