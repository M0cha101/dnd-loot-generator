class Item < ApplicationRecord
  # Most saved items one person can have across all their folders, so one account can't fill the database
  MAX_PER_USER = 500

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
  validate :within_limit, on: :create

  private

  def within_limit
    return unless folder && Item.joins(:folder).where(folders: { user_id: folder.user_id }).count >= MAX_PER_USER

    errors.add(:base, "You've reached the limit of #{MAX_PER_USER} saved items. Delete some to make room.")
  end
end
