class Folder < ApplicationRecord
  belongs_to :user
  has_many :items, dependent: :destroy

  validates :name, presence: true, uniqueness: { scope: :user_id } # two people can both have "Untitled"
end
