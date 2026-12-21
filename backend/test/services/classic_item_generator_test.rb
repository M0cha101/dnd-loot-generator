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

  test "with themes, the title, quirk and history all come from one theme" do
    fire = Theme.create!(name: "Fire")
    fire.title_parts.create!(kind: "prefix", text: "Scorched")
    fire.title_parts.create!(kind: "suffix", text: "of Embers")
    fire.quirks.create!(text: "Always slightly warm")
    fire.histories.create!(text: "Spent decades over a tavern fireplace")

    item = ClassicItemGenerator.new.call(count: 1).first

    base_name = BaseItem.pluck(:name).find { |name| item[:name].include?(name) }
    assert base_name, "title should contain a base item's name"
    assert_includes [ "Scorched #{base_name}", "#{base_name} of Embers", "Scorched #{base_name} of Embers" ], item[:name]
    assert_equal "Always slightly warm. Spent decades over a tavern fireplace.", item[:description]
  end

  test "gives each item a different theme when there are enough" do
    %w[Fire Frost].each do |name|
      theme = Theme.create!(name: name)
      theme.title_parts.create!(kind: "prefix", text: name == "Fire" ? "Scorched" : "Icebound")
      theme.quirks.create!(text: "#{name} quirk")
    end

    items = ClassicItemGenerator.new.call(count: 2) # 2 base item fixtures

    assert_equal [ "Fire quirk.", "Frost quirk." ], items.map { |i| i[:description] }.sort
  end

  test "rolls categories by their weights" do
    # Only weapons can come up, so both picks are the weapon until it runs out
    only_weapons = ClassicItemGenerator.new(category_weights: { "weapons" => 1, "armor" => 0 })
    items = only_weapons.call(count: 2)

    assert_equal [ "weapons" ], items.map { |i| i[:item_type] }
  end

  test "never picks the same base item twice in one roll" do
    items = ClassicItemGenerator.new.call(count: 10)

    assert_equal 2, items.size # 2 generatable base item fixtures
    assert_equal BaseItem.generatable.pluck(:category).sort, items.map { |i| i[:item_type] }.sort
  end

  test "never picks a base item marked not generatable" do
    items = ClassicItemGenerator.new.call(count: 10)

    assert items.none? { |i| i[:name].include?("Potion of Healing") }
    assert items.none? { |i| i[:item_type] == "adventuring-gear" } # the potion is the only gear fixture
  end
end
