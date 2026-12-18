require "test_helper"

class LootGeneratorTest < ActiveSupport::TestCase
  CLASSIC_ITEMS = [{ name: "Longsword", item_type: "weapons", description: "Glows.", source: "classic" }].freeze
  AI_ITEMS = [{ name: "Drowned Compass", item_type: "Wondrous Item", description: "Spins.", source: "ai" }].freeze

  # Stand-ins for the two generators
  class FakeGenerator
    def initialize(result = nil, raises: nil)
      @result = result
      @raises = raises
    end

    def call
      raise @raises if @raises

      @result
    end
  end

  def generate(mode, ai: FakeGenerator.new(AI_ITEMS), ai_enabled: true)
    LootGenerator.new(classic: FakeGenerator.new(CLASSIC_ITEMS), ai: ai, ai_enabled: ai_enabled).call(mode: mode)
  end

  test "with AI switched off, ai mode quietly makes classic loot and never calls the AI" do
    ai = FakeGenerator.new(raises: RuntimeError.new("the AI should not be called"))

    assert_equal({ mode: "classic", items: CLASSIC_ITEMS, notice: nil }, generate("ai", ai: ai, ai_enabled: false))
  end

  test "AI is switched off by default" do
    assert_not Rails.configuration.x.ai_enabled
  end

  test "classic mode uses the classic generator" do
    assert_equal({ mode: "classic", items: CLASSIC_ITEMS, notice: nil }, generate("classic"))
  end

  test "a missing or unknown mode is treated as classic" do
    assert_equal "classic", generate(nil)[:mode]
    assert_equal "classic", generate("nonsense")[:mode]
  end

  test "ai mode uses the AI generator when it works" do
    assert_equal({ mode: "ai", items: AI_ITEMS, notice: nil }, generate("ai"))
  end

  test "falls back to classic with the same plain notice whatever went wrong" do
    errors = [
      GeminiClient::NotConfigured.new("no key"),
      GeminiClient::Error.new("quota", status: 429),
      GeminiClient::Error.new("busy", status: 503),
      GeminiClient::Error.new("bad json"),
      Net::ReadTimeout.new
    ]

    errors.each do |error|
      result = generate("ai", ai: FakeGenerator.new(raises: error))

      assert_equal "classic", result[:mode], error.class.name
      assert_equal CLASSIC_ITEMS, result[:items]
      assert_equal LootGenerator::FALLBACK_NOTICE, result[:notice]
      assert_no_match(/gemini|quota|key|limit/i, result[:notice])
    end
  end
end
