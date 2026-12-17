# Picks which generator to use for POST /api/generate.
# AI mode tries Gemini, and on any failure falls back to Classic with a short notice,
# so the user always gets items. The notice is the same whatever went wrong: the real
# reason (no key, quota, Gemini overloaded, timeout...) only goes to the server log.
#
#   LootGenerator.new.call(mode: "ai")
#   # => { mode: "ai", items: [...], notice: nil }
#   # or, if Gemini failed:
#   # => { mode: "classic", items: [...], notice: FALLBACK_NOTICE }
class LootGenerator
  MODES = %w[classic ai].freeze
  FALLBACK_NOTICE = "Live AI isn't available right now, so here's some Classic loot instead.".freeze

  def initialize(classic: ClassicItemGenerator.new, ai: nil)
    @classic = classic
    @ai = ai # built lazily, so Classic mode never needs a Gemini key
  end

  # `mode` is what was asked for; the returned `mode` is what actually made the items.
  def call(mode:)
    return classic unless mode.to_s == "ai"

    { mode: "ai", items: ai.call, notice: nil }
  rescue StandardError => e # GeminiClient errors, plus network errors like timeouts
    status = " (HTTP #{e.status})" if e.respond_to?(:status) && e.status
    Rails.logger.warn("[LootGenerator] AI failed, falling back to Classic: #{e.class}#{status}: #{e.message}")
    classic(notice: FALLBACK_NOTICE)
  end

  private

  def classic(notice: nil)
    { mode: "classic", items: @classic.call, notice: notice }
  end

  def ai
    @ai ||= AiItemGenerator.new
  end
end
