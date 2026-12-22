require "test_helper"

class ClassicItemGeneratorTest < ActiveSupport::TestCase
  test "combines a base item and a theme's effect into a classic item" do
    item = ClassicItemGenerator.new.call(count: 1).first

    base_name = item[:name].delete_prefix("Scorched ")
    assert_includes BaseItem.pluck(:name), base_name
    assert_equal BaseItem.find_by(name: base_name).category, item[:item_type]
    assert_equal "classic", item[:source]
    assert_equal "Never used.", item[:description] # the least recently used effect
  end

  test "makes one item per base item, up to the count asked for" do
    assert_equal 1, ClassicItemGenerator.new.call(count: 1).size
    assert_equal 2, ClassicItemGenerator.new.call(count: 6).size # only 2 generatable base item fixtures
  end

  test "marks the effect it used" do
    ClassicItemGenerator.new.call(count: 1)

    assert_in_delta Time.current, effects(:never_used).reload.last_used_at, 5.seconds
  end

  test "names the item with the picked effect's prefix and/or suffix" do
    Effect.delete_all
    themes(:fire).effects.create!(applies_to: "weapon", text: "Retracts like a stage prop", prefix: "Prop", suffix: "of Theatrics")

    names = 20.times.map { ClassicItemGenerator.new(random: Random.new(_1)).call(count: 1).first[:name] }

    assert_empty names - [ "Prop Longsword", "Longsword of Theatrics", "Prop Longsword of Theatrics" ]
  end

  test "only gives an item effects that apply to it, and leaves out items nothing fits" do
    Effect.delete_all
    themes(:fire).effects.create!(applies_to: "weapon", text: "Cuts through rope like butter", prefix: "Keen")

    items = ClassicItemGenerator.new.call(count: 10)

    assert_equal [ "weapons" ], items.map { |i| i[:item_type] } # the chain mail has no armor effect
    assert_equal "Cuts through rope like butter.", items.first[:description]
  end

  test "skips themes with no matching effect" do
    hollow = Theme.create!(name: "Hollow")
    hollow.effects.create!(applies_to: "light", text: "Glows", prefix: "Hollow") # fits no fixture item

    5.times do
      items = ClassicItemGenerator.new.call(count: 2)
      assert items.none? { |i| i[:name].start_with?("Hollow") }
    end
  end

  test "gives each item a different theme when there are enough" do
    Effect.delete_all
    %w[Fire Frost].each do |name|
      theme = Theme.find_or_create_by!(name: name)
      theme.effects.create!(applies_to: "any", text: "#{name} effect", prefix: name)
    end

    items = ClassicItemGenerator.new.call(count: 2) # 2 base item fixtures

    assert_equal [ "Fire effect.", "Frost effect." ], items.map { |i| i[:description] }.sort
  end

  test "raises NoEffectsError when no theme has any effects" do
    Effect.delete_all

    assert_raises(ClassicItemGenerator::NoEffectsError) { ClassicItemGenerator.new.call }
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

  # Own vs "any" effects. Only the Longsword (a weapon with no subcategory) can come up in these.
  def weapons_only(random: Random)
    ClassicItemGenerator.new(category_weights: { "weapons" => 1, "armor" => 0 }, random: random)
  end

  def create_effects(theme, applies_to, count)
    count.times { |n| theme.effects.create!(applies_to: applies_to, text: "#{applies_to.capitalize} #{n}", prefix: "P") }
  end

  test "an item with enough own effects gets one about OWN_EFFECT_CHANCE of the time" do
    Effect.delete_all
    create_effects(themes(:fire), "weapon", ClassicItemGenerator::MIN_OWN_EFFECTS)
    create_effects(Theme.create!(name: "Frost"), "any", 3)

    picks = 200.times.map { |seed| weapons_only(random: Random.new(seed)).call(count: 1).first[:description] }
    own_share = picks.count { |d| d.start_with?("Weapon") } / picks.size.to_f

    assert_in_delta ClassicItemGenerator::OWN_EFFECT_CHANCE, own_share, 0.07
  end

  test "an item with too few own effects picks from its own and any effects together" do
    Effect.delete_all
    create_effects(themes(:fire), "weapon", ClassicItemGenerator::MIN_OWN_EFFECTS - 1)
    create_effects(themes(:fire), "any", 4)

    # One theme, so least recently used goes through every effect once before repeating
    picks = Effect.count.times.map do
      travel 1.second # make each pick's timestamp distinct
      weapons_only.call(count: 1).first[:description]
    end

    assert_equal Effect.pluck(:text).map { |t| "#{t}." }.sort, picks.sort
  end

  test "an item with only any effects gets one" do
    Effect.delete_all
    create_effects(themes(:fire), "any", 1)

    assert_equal "Any 0.", weapons_only.call(count: 1).first[:description]
  end

  test "an item that rolls any but has no any effects gets an own one" do
    Effect.delete_all
    create_effects(themes(:fire), "weapon", ClassicItemGenerator::MIN_OWN_EFFECTS)
    always_any = Random.new(1)
    def always_any.rand(*args) = args.empty? ? 0.99 : super

    assert_match(/\AWeapon/, weapons_only(random: always_any).call(count: 1).first[:description])
  end
end
