# A mood for Classic items, e.g. "Fire" or "Time". Each theme has its own title words and
# effects, so everything on one generated item matches.
# Edited in db/seeds/themes.yml.
class Theme < ApplicationRecord
  include LeastRecentlyUsed

  has_many :title_parts, dependent: :destroy
  has_many :effects, dependent: :destroy

  validates :name, presence: true, uniqueness: true

  # Themes with at least one effect for any of these applies_to keys
  scope :with_effects_for, ->(keys) { where(id: Effect.where(applies_to: keys).select(:theme_id)) }

  def prefixes = title_parts.prefix
  def suffixes = title_parts.suffix
end
