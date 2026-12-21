# Classic (non-AI) loot: a random base item, given a theme. The theme supplies the
# title words, quirk and history, so they all match:
#
#   ClassicItemGenerator.new.call(count: 8)
#   # => [{ name: "Weeping Lantern of Lost Hope", item_type: "adventuring-gear",
#   #       description: "Feels cold even in sunlight. Was left on a grave every winter for forty years.",
#   #       source: "classic" }, ...]
#
# Each item's category is rolled using CATEGORY_WEIGHTS, then an item is picked from that
# category, so the big categories (half the library is adventuring gear) don't crowd out the rest.
# No item appears twice in one roll. Base items marked generatable: false (see
# db/seeds/non_generatable.yml) are never picked.
#
# Themes, title words, quirks and histories are all taken least recently used first,
# so a roll of 8 gets 8 different themes and repeats are rare.
# With no themes in the database, items keep their plain names and take any quirk and history.
class ClassicItemGenerator
  DEFAULT_COUNT = 8

  # How often each category comes up, out of the total (here 100, so these are percentages).
  # Raise one to see more of it. Library categories not listed here get DEFAULT_CATEGORY_WEIGHT.
  CATEGORY_WEIGHTS = {
    "weapons" => 35,
    "adventuring-gear" => 25,
    "tools" => 20,
    "armor" => 20
  }.freeze
  DEFAULT_CATEGORY_WEIGHT = 10

  # `category_weights` and `random` can be swapped out in tests
  def initialize(category_weights: CATEGORY_WEIGHTS, random: Random)
    @category_weights = category_weights
    @random = random
  end

  def call(count: DEFAULT_COUNT)
    base_items = pick_base_items(count)
    return [] if base_items.empty?

    themes = Theme.take_least_recently_used(base_items.size)
    return untitled_items(base_items) if themes.empty?

    base_items.each_with_index.map do |base_item, i|
      # If there are fewer themes than items, reuse them in order
      themed_item(base_item, themes[i % themes.size])
    end
  end

  private

  # Rolls a category for each item, then takes an unused item from it.
  # A category that runs out drops out of the rolls, so a small library still fills the count.
  def pick_base_items(count)
    pools = BaseItem.generatable.group_by(&:category).transform_values { |items| items.shuffle(random: @random) }

    picked = []
    count.times do
      available = pools.keys.select { |category| pools[category].any? }
      category = weighted_pick(available)
      break if category.nil? # nothing left to pick

      picked << pools[category].pop
    end
    picked
  end

  # Picks one category, more often the higher its weight. nil if none can be picked.
  def weighted_pick(categories)
    weights = categories.map { |category| @category_weights.fetch(category, DEFAULT_CATEGORY_WEIGHT) }
    total = weights.sum
    return nil if total <= 0

    roll = @random.rand(total)
    categories.zip(weights).each do |category, weight|
      return category if roll < weight

      roll -= weight
    end
  end

  def themed_item(base_item, theme)
    prefix = theme.prefixes.take_least_recently_used.first
    suffix = theme.suffixes.take_least_recently_used.first
    quirk = theme.quirks.take_least_recently_used.first
    history = theme.histories.take_least_recently_used.first

    {
      name: ItemTitle.build(base_item.name, prefix: prefix&.text, suffix: suffix&.text),
      item_type: base_item.category,
      description: ItemDescription.build(quirk&.text, history&.text),
      source: "classic"
    }
  end

  # The pre-themes behavior: plain names, with any quirk and history
  def untitled_items(base_items)
    quirks = Quirk.take_least_recently_used(base_items.size)
    histories = History.take_least_recently_used(base_items.size)

    base_items.each_with_index.map do |base_item, i|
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
