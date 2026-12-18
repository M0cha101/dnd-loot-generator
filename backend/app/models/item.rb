class Item < ApplicationRecord
  belongs_to :folder

  # validate: true turns an unknown source into a normal validation error (422), not a crash (500)
  enum :source, {
    official: "official",
    classic: "classic", # shown as "Generated"
    ai: "ai",
    custom: "custom"
  }, validate: true

  # Generated names top out around 70 characters; these leave room without allowing huge text
  validates :name, presence: true, length: { maximum: 100 }
  validates :item_type, length: { maximum: 50 }
  validates :description, length: { maximum: 2000 }
end
