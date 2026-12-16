# A small odd detail added to a generated item, e.g. "Hums quietly at night".
# last_used_at is set when the generator picks it, so recently used quirks can be skipped.
class Quirk < ApplicationRecord
  include LeastRecentlyUsed

  validates :text, presence: true
end
