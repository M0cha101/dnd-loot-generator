require "test_helper"

class BaseItemImporterTest < ActiveSupport::TestCase
  test "flips catalogue-style names to natural order" do
    assert_equal "Glass Bottle", BaseItemImporter.natural_name("Bottle, Glass")
    assert_equal "Map or Scroll Case", BaseItemImporter.natural_name("Case, Map or Scroll")
    assert_equal "Level 1 Spell Scroll", BaseItemImporter.natural_name("Spell Scroll, Level 1")
  end

  test "leaves ordinary names alone" do
    assert_equal "Longsword", BaseItemImporter.natural_name("Longsword")
    assert_equal "Alchemist's Fire", BaseItemImporter.natural_name("Alchemist's Fire")
  end

  test "leaves names with more than one comma alone" do
    assert_equal "A, B, C", BaseItemImporter.natural_name("A, B, C")
  end
end
