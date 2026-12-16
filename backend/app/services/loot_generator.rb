# Picks which generator to use for POST /api/generate.
# AI mode tries Gemini, and on any failure falls back to Classic with a notice saying why,
# so the user always gets items.
#
#   LootGenerator.new.call(mode: "ai")
#   # => { mode: "ai", items: [...], notice: nil }
#   # or, if Gemini failed:
#   # => { mode: "classic", items: [...], notice: "Gemini is busy right now, ..." }
class LootGenerator
  MODES = %w[classic ai].freeze

  def initialize(classic: ClassicItemGenerator.new, ai: nil)
    @classic = classic
    @ai = ai # built lazily, so Classic mode never needs a Gemini key
  end

  # `mode` is what was asked for; the returned `mode` is what actually made the items.
  def call(mode:)
    return classic unless mode.to_s == "ai"

    { mode: "ai", items: ai.call, notice: nil }
  rescue StandardError => e # GeminiClient errors, plus network errors like timeouts
    Rails.logger.warn("[LootGenerator] AI failed, falling back to Classic: #{e.class}: #{e.message}")
    classic(notice: fallback_notice(e))
  end

  private

  def classic(notice: nil)
    { mode: "classic", items: @classic.call, notice: notice }
  end

  def ai
    @ai ||= AiItemGenerator.new
  end

  def fallback_notice(error)
    reason =
      if error.is_a?(GeminiClient::NotConfigured)
        "Live AI isn't set up yet"
      elsif error.respond_to?(:status) && error.status == 429
        "The free AI limit has been reached for now"
      elsif error.respond_to?(:status) && error.status == 503
        "Gemini is busy right now"
      else
        "Live AI didn't work this time"
      end
    "#{reason}, so these are Classic items."
  end
end
