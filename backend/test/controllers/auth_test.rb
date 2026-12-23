require "test_helper"

# Signing up, logging in and out, and what happens without a login
class AuthTest < ActionDispatch::IntegrationTest
  test "signing up creates the user, hashes the password and logs in" do
    assert_difference("User.count", 1) do
      post "/api/users", params: { user: { email: "  New@Example.com ", password: "hunter2hunter2" } }, as: :json
    end

    assert_response :created
    assert_equal({ "id" => User.last.id, "email" => "new@example.com" }, response.parsed_body)
    assert_not_equal "hunter2hunter2", User.last.password_digest

    get "/api/session"
    assert_response :success
    assert_equal "new@example.com", response.parsed_body["email"]
  end

  test "sign up rejects a taken email and a short password" do
    assert_no_difference("User.count") do
      post "/api/users", params: { user: { email: "ADVENTURER@example.com", password: "short" } }, as: :json
    end

    assert_response :unprocessable_entity
    assert response.parsed_body["email"].present?
    assert response.parsed_body["password"].present?
  end

  test "logging in with the right password, in any email case" do
    post "/api/session", params: { email: "Adventurer@Example.com", password: "password123" }, as: :json

    assert_response :success
    assert_equal users(:one).id, response.parsed_body["id"]
    assert_nil response.parsed_body["password_digest"]
  end

  test "a wrong password and an unknown email get the same answer" do
    post "/api/session", params: { email: users(:one).email, password: "wrong-password" }, as: :json
    assert_response :unauthorized
    wrong_password = response.parsed_body

    post "/api/session", params: { email: "nobody@example.com", password: "password123" }, as: :json
    assert_response :unauthorized
    assert_equal wrong_password, response.parsed_body
  end

  test "logging out ends the session" do
    sign_in_as users(:one)

    delete "/api/session"
    assert_response :no_content

    get "/api/session"
    assert_response :unauthorized
  end

  test "changes without the X-Requested-With header are refused, so other sites can't forge them" do
    sign_in_as users(:one)

    assert_no_difference("Folder.count") do
      post "/api/folders", params: { folder: { name: "Forged" } }, as: :json, headers: { "X-Requested-With" => nil }
    end
    assert_response :forbidden

    assert_no_difference("Folder.count") do
      delete "/api/folders/#{folders(:one).id}", headers: { "X-Requested-With" => nil }
    end
    assert_response :forbidden

    get "/api/folders" # reading doesn't need it
    assert_response :success
  end

  test "everything else needs a login" do
    get "/api/session"
    assert_response :unauthorized

    get "/api/folders"
    assert_response :unauthorized

    get "/api/base_items"
    assert_response :unauthorized

    post "/api/folders", params: { folder: { name: "Guest stash" } }, as: :json
    assert_response :unauthorized
  end

  test "guests can generate loot without logging in" do
    post "/api/generate", as: :json

    assert_response :success
    assert_equal "classic", response.parsed_body["mode"]
    assert_equal 2, response.parsed_body["items"].size # 2 base item fixtures
  end
end
