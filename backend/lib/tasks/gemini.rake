namespace :gemini do
  desc "Send one prompt to Gemini and print the reply"
  task :try, [:prompt] => :environment do |_, args|
    prompt = args[:prompt].presence || "Invent one D&D magic item. Give it a name, a quirk and a short history."
    puts GeminiClient.new.generate(prompt)
  end

  ITEM_COUNT = 6

  # The shape of one item. The "description" on each field tells Gemini what to put there,
  # written to match the style of db/seeds/quirks.yml and histories.yml.
  ITEM_SCHEMA = {
    type: "OBJECT",
    properties: {
      name: { type: "STRING", description: "The item's name, at most 6 words, e.g. \"Lantern of the Lost Road\"" },
      item_type: {
        type: "STRING",
        enum: ["Weapon", "Armor", "Adventuring Gear", "Tool", "Potion", "Ring", "Wondrous Item", "Scroll", "Wand"]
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

  # The shape Gemini must reply in: { "items": [ ...exactly ITEM_COUNT items... ] }
  ITEMS_SCHEMA = {
    type: "OBJECT",
    properties: {
      items: { type: "ARRAY", items: ITEM_SCHEMA, minItems: ITEM_COUNT, maxItems: ITEM_COUNT }
    },
    required: ["items"]
  }.freeze

  desc "Ask Gemini for #{ITEM_COUNT} items as JSON (name, item_type, quirk, history) and print them"
  task :items, [:theme] => :environment do |_, args|
    prompt = "Invent #{ITEM_COUNT} original D&D items. Make each one different in type and tone"
    prompt += ", with this theme: #{args[:theme]}" if args[:theme].present?
    items = GeminiClient.new.generate_json(prompt, schema: ITEMS_SCHEMA)["items"]
    puts JSON.pretty_generate(items)
    puts "(#{items.size} items)"
  end
end
