# Reads db/seeds/subcategories.yml: category key -> subcategory -> item names, e.g.
#   { "weapon" => { "reach" => ["Glaive", ...], ... }, "gear" => { "light" => ["Candle", ...] } }
# Every subcategory key is also an effects applies_to key (see Effect.applies_to_values), so the
# file is read fresh each time: edit it, and the new keys count right away.
module Subcategories
  FILE = Rails.root.join("db/seeds/subcategories.yml")

  module_function

  def all
    YAML.load_file(FILE)
  end

  # Every subcategory key, across all categories
  def keys(groups = all)
    groups.values.flat_map(&:keys)
  end

  # Raises if the file names an unknown category key, or uses one subcategory key twice
  # (or reuses "any" or a category key), since applies_to couldn't tell them apart.
  def check!(groups = all)
    unknown = groups.keys - BaseItem::CATEGORY_KEYS.values
    raise "subcategories.yml: unknown category key(s): #{unknown.join(', ')}. Use: #{BaseItem::CATEGORY_KEYS.values.join(', ')}" if unknown.any?

    reserved = [ "any", *BaseItem::CATEGORY_KEYS.values ]
    clashes = keys(groups).tally.select { |key, count| count > 1 || reserved.include?(key) }.keys
    raise "subcategories.yml: subcategory key(s) used more than once, or clashing with any/a category key: #{clashes.join(', ')}" if clashes.any?
  end
end
