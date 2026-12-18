class Folder < ApplicationRecord
  belongs_to :user
  has_many :items, dependent: :destroy

  validates :name, presence: true, length: { maximum: 50 }, uniqueness: { scope: :user_id } # two people can both have "Untitled"
end
