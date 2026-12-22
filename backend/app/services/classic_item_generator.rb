# Classic (non-AI) loot: a random base item, given one effect (what the item does) from a theme.
# The effect also names the item, with its prefix or suffix (now and then both; see Effect#title_for):
#
#   ClassicItemGenerator.new.call(count: 8)
#   # => [{ name: "Prop Shortsword", item_type: "weapons",
#   #       description: "The blade slides back into the hilt on impact.", source: "classic" }, ...]
#
# Each item's category is rolled using CATEGORY_WEIGHTS, then an item is picked from that
# category, so the big categories (half the library is adventuring gear) don't crowd out the rest.
# No item appears twice in one roll. Base items marked generatable: false (see
# db/seeds/non_generatable.yml) are never picked.
#
# An effect only goes on items it fits: its applies_to must be one of the item's
# BaseItem#effect_keys (its category key, its subcategory, or "any"). Items no effect fits
# are left out of the roll, and if nothing fits at all, call raises NoEffectsError.
#
# Items mostly get effects made for their own kind: an item with at least MIN_OWN_EFFECTS effects
# for its category or subcategory takes one of those OWN_EFFECT_CHANCE of the time, and an "any"
# effect the rest. With fewer, it picks from its own and "any" effects together, so it doesn't
# repeat the same one or two. If the rolled group is empty, the other one is used.
#
# Themes and effects are both taken least recently used first,
# so a roll of 8 gets 8 different themes (when there are enough) and repeats are rare.
class ClassicItemGenerator
  DEFAULT_COUNT = 8

  # How often (out of 1) an item with enough effects of its own gets one of them instead of an "any" effect
  OWN_EFFECT_CHANCE = 0.8
  # Below this many own effects, an item picks from its own and "any" effects together
  MIN_OWN_EFFECTS = 3

  # Raised when no generatable item has a matching effect, e.g. while the theme files have no effects yet
  class NoEffectsError < StandardError
    def initialize(msg = "There's no loot to roll yet: no theme has any effects. Try again soon!")
      super
    end
  end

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
    raise NoEffectsError if base_items.empty?

    used_theme_ids = []
    base_items.map do |base_item|
      keys = pick_effect_keys(base_item)
      theme = pick_theme(keys, used_theme_ids)
      used_theme_ids << theme.id
      themed_item(base_item, theme, keys)
    end
  end

  private

  # Rolls a category for each item, then takes an unused item from it.
  # A category that runs out drops out of the rolls, so a small library still fills the count.
  # Only items that some theme has an effect for are in the running.
  def pick_base_items(count)
    pools = items_with_effects.group_by(&:category).transform_values { |items| items.shuffle(random: @random) }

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

  # Generatable items that at least one theme's effect fits
  def items_with_effects
    keys = Effect.distinct.pluck(:applies_to)
    BaseItem.generatable.select { |base_item| base_item.effect_keys.intersect?(keys) }
  end

  # Which applies_to keys this item's effect comes from this time: its own (category and
  # subcategory) or "any", as described at the top. Always keys with at least one effect, because
  # pick_base_items only picks items that have one.
  def pick_effect_keys(base_item)
    own = base_item.effect_keys - [ "any" ]
    return base_item.effect_keys if Effect.where(applies_to: own).count < MIN_OWN_EFFECTS

    rolled, other = @random.rand < OWN_EFFECT_CHANCE ? [ own, [ "any" ] ] : [ [ "any" ], own ]
    Effect.exists?(applies_to: rolled) ? rolled : other
  end

  # The least recently used theme with an effect for these keys, preferring one this roll
  # hasn't used yet. Every picked item has one, because pick_base_items checked.
  def pick_theme(keys, used_theme_ids)
    themes = Theme.with_effects_for(keys)
    themes.where.not(id: used_theme_ids).take_least_recently_used.first ||
      themes.take_least_recently_used.first
  end

  def themed_item(base_item, theme, keys)
    effect = theme.effects.where(applies_to: keys).take_least_recently_used.first

    {
      name: effect.title_for(base_item.name, random: @random),
      item_type: base_item.category,
      description: ItemDescription.build(effect.text),
      source: "classic"
    }
  end
end
