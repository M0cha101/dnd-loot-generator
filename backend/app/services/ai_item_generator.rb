# AI loot: asks Gemini to invent items, then shapes them like ClassicItemGenerator's,
# so the frontend gets the same fields whichever mode made them.
#
#   AiItemGenerator.new.call(count: 8, theme: "cursed and nautical")
#   # => [{ name: "Navigator's Compass of False North", item_type: "Adventuring Gear",
#   #       description: "Needle spins uncontrollably near freshwater. Led an entire fleet into the Maelstrom Gate.",
#   #       source: "ai" }, ...]
class AiItemGenerator
  DEFAULT_COUNT = 8
  INSPIRATION_COUNT = 4 # how many random objects from config/ai_inspirations.yml go in each prompt

  # The shape of one item. The "description" on each field tells Gemini what to put there,
  # written to match the style of db/seeds/quirks.yml and histories.yml.
  ITEM_SCHEMA = {
    type: "OBJECT",
    properties: {
      name: { type: "STRING", description: "The item's name, at most 6 words, e.g. \"Lantern of the Lost Road\"" },
      item_type: {
        type: "STRING",
        description: "A short category of 1-2 words, e.g. Weapon, Armor, Ring, Game, Instrument, Clothing, " \
                     "Trinket, Kitchenware, Toy"
      },
      quirk: {
        type: "STRING",
        description: "One short odd or sensory detail, under 10 words, no ending period, e.g. \"Hums quietly at night\""
      },
      history: {
        type: "STRING",
        description: "One sentence of backstory, under 20 words, no ending period, " \
                     "e.g. \"Spent decades hanging over a tavern fireplace\""
      }
    },
    required: %w[name item_type quirk history],
    propertyOrdering: %w[name item_type quirk history]
  }.freeze

  # The client can be swapped, e.g. for a fake in tests or another AI provider later.
  # It just needs a generate_json(prompt, schema:) method.
  def initialize(client: GeminiClient.new)
    @client = client
  end

  def call(count: DEFAULT_COUNT, theme: nil)
    reply = @client.generate_json(prompt(count, theme), schema: items_schema(count))
    items = Array(reply["items"]).filter_map { |raw| shape(raw) }.first(count)
    raise GeminiClient::Error, "Gemini didn't return any usable items" if items.empty?

    items
  end

  private

  def prompt(count, theme)
    text = "Invent #{count} original D&D items. Make them varied and surprising: " \
           "a mix of classic gear like weapons and armor alongside unusual everyday objects. " \
           "Draw inspiration from things like #{inspirations.to_sentence}."
    theme.present? ? "#{text} Theme: #{theme}." : text
  end

  # A few random objects, so each request nudges Gemini somewhere different
  def inspirations
    self.class.inspiration_list.sample(INSPIRATION_COUNT)
  end

  def self.inspiration_list
    @inspiration_list ||= YAML.load_file(Rails.root.join("config/ai_inspirations.yml"))
  end

  # { "items": [ ...exactly `count` items... ] }
  def items_schema(count)
    {
      type: "OBJECT",
      properties: { items: { type: "ARRAY", items: ITEM_SCHEMA, minItems: count, maxItems: count } },
      required: ["items"]
    }
  end

  # Gemini's raw item -> the same shape ClassicItemGenerator returns.
  # Returns nil (so it's skipped) if a field is missing or blank.
  def shape(raw)
    name, item_type, quirk, history = raw.values_at("name", "item_type", "quirk", "history").map { |v| v.to_s.strip }
    return if [name, quirk, history].any?(&:blank?)

    {
      name: name,
      item_type: item_type.presence || "Wondrous Item",
      description: ItemDescription.build(quirk, history),
      source: "ai"
    }
  end
end
