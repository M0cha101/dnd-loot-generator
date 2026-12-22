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

  test "a folder past the limit isn't created, and the others are untouched" do
    user = users(:one)
    rows = (user.folders.count...Folder::MAX_PER_USER).map { |n| { user_id: user.id, name: "Filler #{n}", position: n } }
    Folder.insert_all(rows)
    before = user.folders.order(:id).pluck(:id, :name)

    post "/api/folders", params: { folder: { name: "One too many" } }, as: :json

    assert_response :unprocessable_entity
    assert_match "limit of #{Folder::MAX_PER_USER} folders", response.parsed_body["base"].first
    assert_equal before, user.folders.order(:id).pluck(:id, :name)
  end

  test "the folder limit is per person" do
    rows = Folder::MAX_PER_USER.times.map { |n| { user_id: users(:two).id, name: "Filler #{n}" } }
    Folder.insert_all(rows)

    post "/api/folders", params: { folder: { name: "Still fine" } }, as: :json
    assert_response :created
  end

  test "a user_id in the body is ignored, so folders can't be made or moved into someone else's account" do
    post "/api/folders", params: { folder: { name: "Gift", user_id: users(:two).id } }, as: :json
    assert_response :created
    folder = Folder.find(response.parsed_body["id"])
    assert_equal users(:one), folder.user

    patch "/api/folders/#{folder.id}", params: { folder: { user_id: users(:two).id } }, as: :json
    assert_equal users(:one), folder.reload.user
  end

  test "folder names can't be longer than 50 characters" do
    post "/api/folders", params: { folder: { name: "x" * 51 } }, as: :json
    assert_response :unprocessable_entity

    post "/api/folders", params: { folder: { name: "x" * 50 } }, as: :json
    assert_response :created
  end
end
