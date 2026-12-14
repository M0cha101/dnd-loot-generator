class Item < ApplicationRecord
  belongs_to :folder

    enum :source, {
    official: "official",
    classic: "classic",
    ai: "ai",
    custom: "custom"
  }
end
