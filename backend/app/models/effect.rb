# What a generated item does, e.g. "Sheds bright light for 10 feet when you speak its name".
# Each effect belongs to a theme and says which items it fits (applies_to), so a lantern never
# gets a weapon's effect. Edited in db/seeds/themes.yml.
# last_used_at is set when the generator picks it, so recently used effects can be skipped.
class Effect < ApplicationRecord
  include LeastRecentlyUsed

  # A gear subcategory, as set from db/seeds/gear_subcategories.yml
  GEAR_SUBCATEGORIES = %w[light container focus clothing climbing trap camping utility].freeze
  # Everything applies_to can be: any item, a category key (see BaseItem::CATEGORY_KEYS) or a gear subcategory
  APPLIES_TO = [ "any", *BaseItem::CATEGORY_KEYS.values, *GEAR_SUBCATEGORIES ].freeze

  belongs_to :theme

  validates :text, presence: true
  validates :applies_to, inclusion: { in: APPLIES_TO }
end
