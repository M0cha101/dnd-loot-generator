require "test_helper"

class BaseItemTest < ActiveSupport::TestCase
  test "effect_keys are the category key, the subcategory and any" do
    assert_equal %w[weapon any], base_items(:one).effect_keys
    assert_equal %w[gear light any], BaseItem.new(category: "adventuring-gear", subcategory: "light").effect_keys
  end
end
