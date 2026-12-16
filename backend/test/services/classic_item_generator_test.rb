require "test_helper"

class ClassicItemGeneratorTest < ActiveSupport::TestCase
  test "combines a base item, quirk and history into a classic item" do
    item = ClassicItemGenerator.new.call(count: 1).first

    assert_includes BaseItem.pluck(:name), item[:name]
    assert_equal BaseItem.find_by(name: item[:name]).category, item[:item_type]
    assert_equal "classic", item[:source]
    # The least recently used quirk and history (the never-used fixtures)
    assert_equal "Never used. Never used.", item[:description]
  end

  test "makes one item per base item, up to the count asked for" do
    assert_equal 1, ClassicItemGenerator.new.call(count: 1).size
    assert_equal 2, ClassicItemGenerator.new.call(count: 6).size # only 2 base item fixtures
  end

  test "marks the quirks and histories it used" do
    ClassicItemGenerator.new.call(count: 1)

    assert_in_delta Time.current, quirks(:never_used).reload.last_used_at, 5.seconds
    assert_in_delta Time.current, histories(:never_used).reload.last_used_at, 5.seconds
  end

  test "still works without any quirks or histories" do
    Quirk.delete_all
    History.delete_all

    item = ClassicItemGenerator.new.call(count: 1).first
    assert_nil item[:description]
  end
end
