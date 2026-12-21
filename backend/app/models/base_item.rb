class BaseItem < ApplicationRecord
  # Library category -> the key effects use for it in applies_to (see Effect.applies_to_values)
  CATEGORY_KEYS = {
    "weapons" => "weapon",
    "armor" => "armor",
    "tools" => "tool",
    "adventuring-gear" => "gear"
  }.freeze

  validates :srd_index, uniqueness: true

  # The items the generator may pick from (see db/seeds/non_generatable.yml)
  scope :generatable, -> { where(generatable: true) }

  # The applies_to values whose effects fit this item, e.g. a Torch => ["gear", "light", "any"]
  def effect_keys
    [ CATEGORY_KEYS[category], subcategory, "any" ].compact
  end
end
