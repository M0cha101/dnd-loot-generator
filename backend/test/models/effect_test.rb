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
    assert_not Effect.new(theme: themes(:fire), applies_to: "any", text: "").valid?
  end

  test "applies_to must be one of the allowed keys" do
    assert Effect.new(theme: themes(:fire), applies_to: "light", text: "Glows").valid?
    assert Effect.new(theme: themes(:fire), applies_to: "reach", text: "Glows").valid? # from subcategories.yml
    assert_not Effect.new(theme: themes(:fire), applies_to: "weapons", text: "Glows").valid? # category name, not key
    assert_not Effect.new(theme: themes(:fire), text: "Glows").valid?
  end
end
