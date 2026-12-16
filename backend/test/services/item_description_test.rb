require "test_helper"

class ItemDescriptionTest < ActiveSupport::TestCase
  test "joins parts into capitalized sentences" do
    assert_equal "Smells like dirt. Spent a century at the bottom of a lake.",
                 ItemDescription.build("smells like dirt", "Spent a century at the bottom of a lake")
  end

  test "keeps existing ending punctuation" do
    assert_equal "Hums! Was lost?", ItemDescription.build("Hums!", "Was lost?")
  end

  test "skips missing parts and returns nil when there are none" do
    assert_equal "Glows faintly.", ItemDescription.build(nil, "glows faintly")
    assert_nil ItemDescription.build(nil, "  ")
  end
end
