# A small odd detail added to a generated item, e.g. "Hums quietly at night".
# last_used_at is set when the generator picks it, so recently used quirks can be skipped.
class Quirk < ApplicationRecord
  include LeastRecentlyUsed

  belongs_to :theme, optional: true # quirks from before themes have none

  validates :text, presence: true
end
