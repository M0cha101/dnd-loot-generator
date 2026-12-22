# What a generated item does, e.g. "Sheds bright light for 10 feet when you speak its name".
# Each effect belongs to a theme and says which items it fits (applies_to), so a lantern never
# gets a weapon's effect. Its prefix and/or suffix name the item: "Prop" + "Shortsword" (see title_for).
# Edited in db/seeds/themes/ (one file per theme).
# last_used_at is set when the generator picks it, so recently used effects can be skipped.
class Effect < ApplicationRecord
  include LeastRecentlyUsed

  belongs_to :theme

  validates :text, presence: true
  validate :prefix_or_suffix
  validates :applies_to, inclusion: { in: ->(_effect) { applies_to_values } }

  # Everything applies_to can be: any item, a category key (weapon, armor, tool, gear), or any
  # subcategory key from db/seeds/subcategories.yml
  def self.applies_to_values
    [ "any", *BaseItem::CATEGORY_KEYS.values, *Subcategories.keys ]
  end

  # How often an effect with both a prefix and a suffix uses both, out of 1. The rest of the
  # time it's a coin flip between them, so names stay short and one effect gets two names.
  BOTH_CHANCE = 0.15

  # The item's generated name. With only a prefix or only a suffix, that's the one used.
  # With both, it's usually just one of them (half and half), and now and then both:
  #   effect.title_for("Shortsword") # => "Prop Shortsword", "Shortsword of Theatrics",
  #                                  #    or now and then "Prop Shortsword of Theatrics"
  # `random` can be swapped out in tests.
  def title_for(item_name, random: Random)
    first, last = prefix.presence, suffix.presence
    if first && last && random.rand >= BOTH_CHANCE
      random.rand < 0.5 ? last = nil : first = nil
    end
    [ first, item_name, last ].compact.join(" ")
  end

  private

  def prefix_or_suffix
    errors.add(:base, "needs a prefix or a suffix") if prefix.blank? && suffix.blank?
  end
end
