# What a generated item does, e.g. "Sheds bright light for 10 feet when you speak its name".
# Each effect belongs to a theme and says which items it fits (applies_to), so a lantern never
# gets a weapon's effect. Its prefix and/or suffix name the item: "Prop" + "Shortsword".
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

  # The item's generated name: the prefix and suffix around it, skipping a blank one
  #   effect.title_for("Shortsword") # => "Prop Shortsword"
  def title_for(item_name)
    [ prefix, item_name, suffix ].compact_blank.join(" ")
  end

  private

  def prefix_or_suffix
    errors.add(:base, "needs a prefix or a suffix") if prefix.blank? && suffix.blank?
  end
end
