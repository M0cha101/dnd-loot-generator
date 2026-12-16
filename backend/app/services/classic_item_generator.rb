# Classic (non-AI) loot: combines a random base item with a quirk and a history.
# Quirks and histories are taken least recently used first, so repeats are rare.
#
#   ClassicItemGenerator.new.call(count: 6)
#   # => [{ name: "Longsword", item_type: "weapons",
#   #       description: "Hums quietly at night. Spent a century at the bottom of a lake.",
#   #       source: "classic" }, ...]
class ClassicItemGenerator
  DEFAULT_COUNT = 6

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
        description: describe(quirk&.text, history&.text),
        source: "classic"
      }
    end
  end

  private

  # "smells like dirt" + "Spent a century at the bottom of a lake"
  # => "Smells like dirt. Spent a century at the bottom of a lake."
  def describe(*parts)
    parts.compact.map { |text| sentence(text) }.join(" ").presence
  end

  # Capitalize the first letter and make sure it ends with punctuation
  def sentence(text)
    text = text.strip
    text = text[0].upcase + text[1..]
    text.match?(/[.!?]\z/) ? text : "#{text}."
  end
end
