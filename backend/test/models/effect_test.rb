require "test_helper"

class EffectTest < ActiveSupport::TestCase
  test "least_recently_used puts never used first, then oldest to newest" do
    assert_equal [effects(:never_used), effects(:used_long_ago), effects(:used_recently)],
                 Effect.least_recently_used.to_a
  end

  test "take_least_recently_used returns the least recent ones and marks them used now" do
    picked = Effect.take_least_recently_used(2)

    assert_equal [effects(:never_used), effects(:used_long_ago)], picked
    picked.each do |effect|
      assert_in_delta Time.current, effect.reload.last_used_at, 5.seconds
    end
    # Not picked, so still stamped about an hour ago (the fixture's time is set when fixtures load,
    # which can be a while before this test runs, so don't compare it to the clock to the second)
    assert_operator effects(:used_recently).reload.last_used_at, :<, 30.minutes.ago
  end

  test "taking one at a time cycles through every effect before repeating" do
    picks = 3.times.map do
      travel 1.second # make each pick's timestamp distinct
      Effect.take_least_recently_used.first
    end

    assert_equal [effects(:never_used), effects(:used_long_ago), effects(:used_recently)], picks

    travel 1.second
    assert_equal effects(:never_used), Effect.take_least_recently_used.first
  end

  test "asking for more than exist returns them all" do
    assert_equal 3, Effect.take_least_recently_used(10).size
  end

  test "requires text" do
    assert_not Effect.new(theme: themes(:fire), applies_to: "any", text: "", prefix: "Scorched").valid?
  end

  test "applies_to must be one of the allowed keys" do
    assert Effect.new(theme: themes(:fire), applies_to: "light", text: "Glows", prefix: "Glowing").valid?
    assert Effect.new(theme: themes(:fire), applies_to: "reach", text: "Glows", prefix: "Glowing").valid? # from subcategories.yml
    assert_not Effect.new(theme: themes(:fire), applies_to: "weapons", text: "Glows", prefix: "Glowing").valid? # category name, not key
    assert_not Effect.new(theme: themes(:fire), text: "Glows", prefix: "Glowing").valid?
  end

  test "needs a prefix or a suffix" do
    effect = Effect.new(theme: themes(:fire), applies_to: "any", text: "Glows")
    assert_not effect.valid?

    effect.suffix = "of Light"
    assert effect.valid?
  end

  # Stands in for Random: rand returns the given numbers in order
  class FixedRandom
    def initialize(*numbers) = @numbers = numbers
    def rand = @numbers.shift
  end

  test "title_for uses the only one there is, without rolling" do
    assert_equal "Prop Shortsword", Effect.new(prefix: "Prop").title_for("Shortsword", random: FixedRandom.new)
    assert_equal "Shortsword of Theatrics",
                 Effect.new(prefix: "", suffix: "of Theatrics").title_for("Shortsword", random: FixedRandom.new)
  end

  test "title_for with both usually picks one, half and half" do
    effect = Effect.new(prefix: "Prop", suffix: "of Theatrics")

    assert_equal "Prop Shortsword", effect.title_for("Shortsword", random: FixedRandom.new(0.9, 0.2))
    assert_equal "Shortsword of Theatrics", effect.title_for("Shortsword", random: FixedRandom.new(0.9, 0.7))
  end

  test "title_for with both uses both now and then" do
    effect = Effect.new(prefix: "Prop", suffix: "of Theatrics")

    assert_equal "Prop Shortsword of Theatrics",
                 effect.title_for("Shortsword", random: FixedRandom.new(Effect::BOTH_CHANCE - 0.01))
  end

  test "title_for with both comes out every way over many rolls" do
    effect = Effect.new(prefix: "Prop", suffix: "of Theatrics")
    names = 300.times.map { effect.title_for("Shortsword", random: Random.new(_1)) }.tally

    assert_equal [ "Prop Shortsword", "Prop Shortsword of Theatrics", "Shortsword of Theatrics" ], names.keys.sort
    assert_operator names["Prop Shortsword of Theatrics"], :<, names["Prop Shortsword"]
  end
end
