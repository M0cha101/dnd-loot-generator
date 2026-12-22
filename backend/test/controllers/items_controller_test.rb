require "test_helper"

class ItemsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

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

  test "someone else's items can't be listed, added to, edited or deleted" do
    rivals_item = items(:rivals)
    rivals_folder = folders(:rivals)

    get "/api/folders/#{rivals_folder.id}/items"
    assert_response :not_found

    post "/api/folders/#{rivals_folder.id}/items", params: { item: { name: "Sneaky" } }, as: :json
    assert_response :not_found

    patch "/api/items/#{rivals_item.id}", params: { item: { name: "Mine now" } }, as: :json
    assert_response :not_found
    assert_equal "Rival's Dagger", rivals_item.reload.name

    assert_no_difference("Item.count") { delete "/api/items/#{rivals_item.id}" }
    assert_response :not_found
  end

  test "creating an item ignores a folder_id in the body" do
    post "/api/folders/#{folders(:one).id}/items",
         params: { item: { name: "Torch", folder_id: folders(:rivals).id, source: "custom" } }, as: :json

    assert_response :created
    assert_equal folders(:one).id, Item.find(response.parsed_body["id"]).folder_id
  end

  test "an unknown source is a 422, not a crash" do
    assert_no_difference("Item.count") do
      post "/api/folders/#{folders(:one).id}/items", params: { item: { name: "Torch", source: "bogus" } }, as: :json
    end
    assert_response :unprocessable_entity
  end

  test "official, generated and custom items can be saved, but not AI ones while AI is off" do
    %w[official classic custom].each do |source|
      post "/api/folders/#{folders(:one).id}/items", params: { item: { name: "Torch", source: source } }, as: :json
      assert_response :created, source
    end

    post "/api/folders/#{folders(:one).id}/items", params: { item: { name: "Torch", source: "ai" } }, as: :json
    assert_response :unprocessable_entity
    assert_equal ["isn't allowed"], response.parsed_body["source"]
  end

  test "an item past the limit isn't saved, and the others are untouched" do
    user_items = Item.joins(:folder).where(folders: { user_id: users(:one).id })
    room = Item::MAX_PER_USER - user_items.count
    Item.insert_all(room.times.map { |n| { folder_id: folders(:two).id, name: "Filler #{n}", source: "custom" } })
    before = user_items.order(:id).pluck(:id, :name)

    post "/api/folders/#{folders(:one).id}/items", params: { item: { name: "One too many", source: "custom" } }, as: :json

    assert_response :unprocessable_entity
    assert_match "limit of #{Item::MAX_PER_USER} saved items", response.parsed_body["base"].first
    assert_equal before, user_items.order(:id).pluck(:id, :name)
  end

  test "editing an item still works at the limit" do
    room = Item::MAX_PER_USER - Item.joins(:folder).where(folders: { user_id: users(:one).id }).count
    Item.insert_all(room.times.map { |n| { folder_id: folders(:two).id, name: "Filler #{n}", source: "custom" } })
    item = folders(:one).items.first

    patch "/api/items/#{item.id}", params: { item: { name: "Renamed" } }, as: :json

    assert_response :success
    assert_equal "Renamed", item.reload.name
  end

  test "an item needs a name, and nothing can be too long" do
    folder_items = "/api/folders/#{folders(:one).id}/items"

    post folder_items, params: { item: { name: "", source: "custom" } }, as: :json
    assert_response :unprocessable_entity
    assert response.parsed_body["name"].present?

    post folder_items, params: { item: { name: "x" * 101, source: "custom" } }, as: :json
    assert_response :unprocessable_entity

    post folder_items, params: { item: { name: "Torch", description: "x" * 2001, source: "custom" } }, as: :json
    assert_response :unprocessable_entity

    patch "/api/items/#{items(:two).id}", params: { item: { item_type: "x" * 51 } }, as: :json
    assert_response :unprocessable_entity
  end
end
