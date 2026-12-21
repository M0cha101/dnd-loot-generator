# Shared by Theme, TitlePart and Effect: pick the rows that have gone the longest without being
# used, so generated items don't repeat the same theme, title words or effect back to back.
# Needs a nullable `last_used_at` datetime column (nil = never used).
module LeastRecentlyUsed
  extend ActiveSupport::Concern

  included do
    # Oldest first. Never-used rows (nil) come before everything else.
    # Ties, like all the never-used ones, are broken randomly so the order varies.
    scope :least_recently_used, -> {
      order(arel_table[:last_used_at].asc.nulls_first).order(Arel.sql("RANDOM()"))
    }
  end

  class_methods do
    # Takes the `count` least recently used rows and stamps them as used now.
    # Returns them in pick order. Returns fewer if the table has fewer rows.
    #
    #   Effect.take_least_recently_used(6) # => 6 effects, now marked as used
    def take_least_recently_used(count = 1)
      transaction do
        # lock = SELECT ... FOR UPDATE, so two requests at once can't take the same rows
        picked = least_recently_used.limit(count).lock.to_a
        now = Time.current
        where(id: picked.map(&:id)).update_all(last_used_at: now, updated_at: now)
        picked.each { |record| record.last_used_at = now }
      end
    end
  end
end
