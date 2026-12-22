class Folder < ApplicationRecord
  # Most folders one person can have, so one account can't fill the database
  MAX_PER_USER = 50

  belongs_to :user
  has_many :items, dependent: :destroy

  validates :name, presence: true, length: { maximum: 50 }, uniqueness: { scope: :user_id } # two people can both have "Untitled"
  validate :within_limit, on: :create

  private

  def within_limit
    return unless user && user.folders.count >= MAX_PER_USER

    errors.add(:base, "You've reached the limit of #{MAX_PER_USER} folders. Delete one to make room.")
  end
end
