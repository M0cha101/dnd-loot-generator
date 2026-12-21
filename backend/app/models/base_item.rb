class BaseItem < ApplicationRecord
  validates :srd_index, uniqueness: true

  # The items the generator may pick from (see db/seeds/non_generatable.yml)
  scope :generatable, -> { where(generatable: true) }
end
