class BaseItem < ApplicationRecord
  validates :srd_index, uniqueness: true
end
