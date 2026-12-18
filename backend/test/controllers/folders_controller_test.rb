require "test_helper"

class FoldersControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "GET /api/folders lists only the user's own folders" do
    get "/api/folders"

    assert_response :success
    assert_equal ["Dragon's Hoard", "Goblin Camp"], response.parsed_body.map { |f| f["name"] }
  end

  test "POST /api/folders gives the new folder to the logged-in user" do
    post "/api/folders", params: { folder: { name: "Loot Pile" } }, as: :json

    assert_response :created
    assert_equal users(:one), Folder.find(response.parsed_body["id"]).user
  end

  test "folder names only need to be unique per user" do
    post "/api/folders", params: { folder: { name: "Rival's Stash" } }, as: :json
    assert_response :created

    post "/api/folders", params: { folder: { name: "Goblin Camp" } }, as: :json
    assert_response :unprocessable_entity
  end

  test "someone else's folder can't be renamed or deleted" do
    rivals = folders(:rivals)

    patch "/api/folders/#{rivals.id}", params: { folder: { name: "Mine now" } }, as: :json
    assert_response :not_found
    assert_equal "Rival's Stash", rivals.reload.name

    assert_no_difference("Folder.count") { delete "/api/folders/#{rivals.id}" }
    assert_response :not_found
  end

  test "folder names can't be longer than 50 characters" do
    post "/api/folders", params: { folder: { name: "x" * 51 } }, as: :json
    assert_response :unprocessable_entity

    post "/api/folders", params: { folder: { name: "x" * 50 } }, as: :json
    assert_response :created
  end
end
