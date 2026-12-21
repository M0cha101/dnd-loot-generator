require "test_helper"

class SubcategoriesTest < ActiveSupport::TestCase
  test "the real file passes its own checks" do
    assert_nothing_raised { Subcategories.check! }
    assert_includes Subcategories.keys, "light_armor"
  end

  test "a subcategory key can't be used by two categories" do
    error = assert_raises(RuntimeError) do
      Subcategories.check!({ "weapon" => { "heavy" => [] }, "armor" => { "heavy" => [] } })
    end
    assert_match "heavy", error.message
  end

  test "a subcategory key can't be any or a category key" do
    assert_raises(RuntimeError) { Subcategories.check!({ "gear" => { "weapon" => [] } }) }
  end

  test "only the four category keys are allowed" do
    error = assert_raises(RuntimeError) { Subcategories.check!({ "weapons" => { "reach" => [] } }) }
    assert_match "weapons", error.message
  end
end
