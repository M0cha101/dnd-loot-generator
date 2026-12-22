require "test_helper"
require "minitest/mock"

# Rate limits on logging in and signing up, how long a login lasts, and sign-up edge cases
class AuthLimitsTest < ActionDispatch::IntegrationTest
  # Rack::Attack counts in fixed windows (each minute, 3 minutes, hour...). Start every test at the
  # top of an hour, the start of all of them, so a burst of requests can't straddle two windows.
  setup { travel_to Time.utc(2026, 1, 1, 12) }

  test "the 11th login attempt within 3 minutes is refused, even with the right password" do
    10.times do
      post "/api/session", params: { email: users(:one).email, password: "wrong-password" }, as: :json
      assert_response :unauthorized
    end

    post "/api/session", params: { email: users(:one).email, password: "password123" }, as: :json
    assert_response :too_many_requests
    assert_match(/Too many attempts/, response.parsed_body["error"])
  end

  test "login attempts are allowed again once the 3 minutes are up" do
    10.times { post "/api/session", params: { email: users(:one).email, password: "nope" }, as: :json }

    travel 4.minutes do
      sign_in_as users(:one)
    end
  end

  test "the 6th sign-up within an hour is refused" do
    5.times do |i|
      post "/api/users", params: { user: { email: "new#{i}@example.com", password: "password123" } }, as: :json
      assert_response :created
    end

    assert_no_difference("User.count") do
      post "/api/users", params: { user: { email: "new5@example.com", password: "password123" } }, as: :json
    end
    assert_response :too_many_requests
  end

  test "a login ends after 2 weeks without using the app, even with a copied cookie" do
    sign_in_as users(:one)
    copied_cookie = cookies["_loot_session"]

    travel 15.days do
      get "/api/session", headers: { "Cookie" => "_loot_session=#{copied_cookie}" }
      assert_response :unauthorized
    end
  end

  test "using the app keeps the login going" do
    sign_in_as users(:one)

    travel 10.days do
      get "/api/session"
      assert_response :success
    end

    travel 20.days do # 10 days after the last visit
      get "/api/session"
      assert_response :success
    end
  end

  test "a sign-up that loses a race for the same email gets the normal error, not a crash" do
    # Stand in for the moment two sign-ups pass the uniqueness check together and the
    # database's unique index stops the second
    racer = User.new(email: "racer@example.com", password: "password123")
    def racer.save = raise(ActiveRecord::RecordNotUnique, "duplicate key value violates unique constraint")

    User.stub(:new, racer) do
      post "/api/users", params: { user: { email: "racer@example.com", password: "password123" } }, as: :json
    end

    assert_response :unprocessable_entity
    assert_equal ["has already been taken"], response.parsed_body["email"]
  end
end
