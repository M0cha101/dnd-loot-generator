require "test_helper"

class ItemTitleTest < ActiveSupport::TestCase
  test "builds each shape" do
    assert_equal "Lantern of Lost Hope", ItemTitle.build("Lantern", prefix: "Weeping", suffix: "of Lost Hope", shape: :suffix)
    assert_equal "Weeping Lantern", ItemTitle.build("Lantern", prefix: "Weeping", suffix: "of Lost Hope", shape: :prefix)
    assert_equal "Weeping Lantern of Lost Hope",
                 ItemTitle.build("Lantern", prefix: "Weeping", suffix: "of Lost Hope", shape: :both)
  end

  test "a name with 'of' in it only takes a prefix" do
    assert_equal "Blazing Potion of Healing",
                 ItemTitle.build("Potion of Healing", prefix: "Blazing", suffix: "of Embers", shape: :suffix)
    assert_equal "Blazing Potion of Healing",
                 ItemTitle.build("Potion of Healing", prefix: "Blazing", suffix: "of Embers", shape: :both)
  end

  test "uses whichever part it has when the other is missing" do
    assert_equal "Weeping Lantern", ItemTitle.build("Lantern", prefix: "Weeping", shape: :suffix)
    assert_equal "Lantern of Lost Hope", ItemTitle.build("Lantern", suffix: "of Lost Hope", shape: :prefix)
    assert_equal "Lantern", ItemTitle.build("Lantern", shape: :both)
  end

  test "picks shapes by their weights" do
    # rand(100) below 45 is a suffix, 45..79 a prefix, 80..99 both
    assert_equal :suffix, ItemTitle.pick_shape(Struct.new(:n) { def rand(_) = n }.new(0))
    assert_equal :suffix, ItemTitle.pick_shape(Struct.new(:n) { def rand(_) = n }.new(44))
    assert_equal :prefix, ItemTitle.pick_shape(Struct.new(:n) { def rand(_) = n }.new(45))
    assert_equal :both, ItemTitle.pick_shape(Struct.new(:n) { def rand(_) = n }.new(99))
  end
end
