require "test_helper"

class ItemsControllerTest < ActionDispatch::IntegrationTest
  test "PATCH /api/items/:id edits a saved item" do
    item = items(:two)

    patch "/api/items/#{item.id}", params: { item: { name: "Cinderbrand", description: "Still warm.", item_type: "Sword" } },
                                   as: :json

    assert_response :success
    assert_equal "Cinderbrand", response.parsed_body["name"]
    item.reload
    assert_equal ["Cinderbrand", "Still warm.", "Sword"], [item.name, item.description, item.item_type]
  end

  test "editing can't move an item to another folder or change its source" do
    item = items(:two)

    patch "/api/items/#{item.id}", params: { item: { name: "Moved", folder_id: folders(:one).id, source: "official" } },
                                   as: :json

    assert_response :success
    item.reload
    assert_equal "Moved", item.name
    assert_equal folders(:two).id, item.folder_id
    assert_equal "custom", item.source
  end

  test "DELETE /api/items/:id deletes a saved item" do
    item = items(:one)

    assert_difference("Item.count", -1) do
      delete "/api/items/#{item.id}"
    end
    assert_response :no_content
  end

  test "editing or deleting a missing item is a 404" do
    patch "/api/items/0", params: { item: { name: "Nope" } }, as: :json
    assert_response :not_found

    delete "/api/items/0"
    assert_response :not_found
  end
end
