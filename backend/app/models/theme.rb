# A mood for Classic items, e.g. "Mournful" or "Fire". Each theme has its own title words,
# quirks and histories, so everything on one generated item matches.
# Edited in db/seeds/themes.yml.
class Theme < ApplicationRecord
  include LeastRecentlyUsed

  has_many :title_parts, dependent: :destroy
  has_many :quirks, dependent: :destroy
  has_many :histories, dependent: :destroy

  validates :name, presence: true, uniqueness: true

  def prefixes = title_parts.prefix
  def suffixes = title_parts.suffix
end
