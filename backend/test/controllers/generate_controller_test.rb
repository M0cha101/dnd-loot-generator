require "test_helper"

class GenerateControllerTest < ActionDispatch::IntegrationTest
  test "POST /api/generate returns generated items" do
    post "/api/generate"

    assert_response :success
    items = response.parsed_body["items"]
    assert_equal 2, items.size # 2 base item fixtures
    assert_equal %w[description item_type name source], items.first.keys.sort
    assert_equal "classic", items.first["source"]
  end
end
