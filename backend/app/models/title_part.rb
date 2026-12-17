# A word or phrase added to an item's name: a prefix goes before it ("Weeping Lantern"),
# a suffix after it ("Lantern of Lost Hope"). Belongs to a theme.
class TitlePart < ApplicationRecord
  include LeastRecentlyUsed

  belongs_to :theme

  enum :kind, { prefix: "prefix", suffix: "suffix" }

  validates :text, presence: true
end
