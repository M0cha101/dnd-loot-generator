# A bit of backstory added to a generated item.
# last_used_at is set when the generator picks it, so recently used histories can be skipped.
class History < ApplicationRecord
  include LeastRecentlyUsed

  validates :text, presence: true
end
