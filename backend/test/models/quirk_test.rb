require "test_helper"

class QuirkTest < ActiveSupport::TestCase
  test "least_recently_used puts never used first, then oldest to newest" do
    assert_equal [quirks(:never_used), quirks(:used_long_ago), quirks(:used_recently)],
                 Quirk.least_recently_used.to_a
  end

  test "take_least_recently_used returns the least recent ones and marks them used now" do
    picked = Quirk.take_least_recently_used(2)

    assert_equal [quirks(:never_used), quirks(:used_long_ago)], picked
    picked.each do |quirk|
      assert_in_delta Time.current, quirk.reload.last_used_at, 5.seconds
    end
    # Not picked, so still stamped about an hour ago (the fixture's time is set when fixtures load,
    # which can be a while before this test runs, so don't compare it to the clock to the second)
    assert_operator quirks(:used_recently).reload.last_used_at, :<, 30.minutes.ago
  end

  test "taking one at a time cycles through every quirk before repeating" do
    picks = 3.times.map do
      travel 1.second # make each pick's timestamp distinct
      Quirk.take_least_recently_used.first
    end

    assert_equal [quirks(:never_used), quirks(:used_long_ago), quirks(:used_recently)], picks

    travel 1.second
    assert_equal quirks(:never_used), Quirk.take_least_recently_used.first
  end

  test "asking for more than exist returns them all" do
    assert_equal 3, Quirk.take_least_recently_used(10).size
  end

  test "requires text" do
    assert_not Quirk.new(text: "").valid?
  end
end
