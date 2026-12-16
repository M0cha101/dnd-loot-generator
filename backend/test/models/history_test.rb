require "test_helper"

class HistoryTest < ActiveSupport::TestCase
  test "take_least_recently_used picks the least recent and marks it used now" do
    picked = History.take_least_recently_used.first

    assert_equal histories(:never_used), picked
    assert_in_delta Time.current, picked.reload.last_used_at, 5.seconds
  end

  test "requires text" do
    assert_not History.new(text: "").valid?
  end
end
