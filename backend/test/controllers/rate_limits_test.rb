require "test_helper"

# Rate limits from config/initializers/rack_attack.rb (login and sign-up limits are in auth_limits_test.rb)
class RateLimitsTest < ActionDispatch::IntegrationTest
  # Rack::Attack counts in fixed windows (each minute, 3 minutes, hour...). Start every test at the
  # top of an hour, the start of all of them, so a burst of requests can't straddle two windows.
  setup { travel_to Time.utc(2026, 1, 1, 12) }

  # A request as it arrives through Heroku: from the router (a private address), with the visitor's
  # real IP added last to X-Forwarded-For, after anything the visitor sent in that header themselves
  def via_heroku(real_ip, spoofed: nil)
    { "REMOTE_ADDR" => "10.1.2.3", "HTTP_X_FORWARDED_FOR" => [ spoofed, real_ip ].compact.join(", ") }
  end

  test "normal use is never blocked" do
    sign_in_as users(:one)
    get "/api/session"
    get "/api/folders"
    get "/api/base_items"
    10.times do
      post "/api/generate", as: :json
      assert_response :success
    end
    5.times do |n|
      post "/api/folders/#{folders(:one).id}/items", params: { item: { name: "Loot #{n}", source: "classic" } }, as: :json
      assert_response :created
    end
    get "/api/folders/#{folders(:one).id}/items"
    assert_response :success
  end

  test "the 31st roll within a minute gets a 429 with a slow-down message and Retry-After" do
    sign_in_as users(:one)
    30.times do
      post "/api/generate", as: :json
      assert_response :success
    end

    post "/api/generate", as: :json

    assert_response :too_many_requests
    assert_match(/going a bit fast/, response.parsed_body["error"])
    assert_includes 1..60, response.headers["Retry-After"].to_i

    travel 61.seconds do
      post "/api/generate", as: :json
      assert_response :success
    end
  end

  test "the whole API allows 300 requests per 5 minutes from one IP" do
    sign_in_as users(:one) # counts as 1
    299.times { get "/api/folders" }
    assert_response :success

    get "/api/folders"
    assert_response :too_many_requests
  end

  test "one email gets 20 login tries an hour, even spread over many IPs" do
    20.times do |n|
      post "/api/session", params: { email: users(:one).email, password: "nope" }, as: :json, headers: via_heroku("203.0.113.#{n}")
      assert_response :unauthorized
    end

    post "/api/session", params: { email: users(:one).email, password: "password123" }, as: :json, headers: via_heroku("198.51.100.1")
    assert_response :too_many_requests

    # Another account isn't affected
    post "/api/session", params: { email: users(:two).email, password: "password123" }, as: :json, headers: via_heroku("198.51.100.1")
    assert_response :success
  end

  test "behind Heroku, limits use the visitor's real IP and a faked X-Forwarded-For doesn't reset them" do
    10.times do |n|
      post "/api/session", params: { email: "nobody#{n}@example.com", password: "nope" }, as: :json,
                           headers: via_heroku("203.0.113.7", spoofed: "192.0.2.#{n}")
      assert_response :unauthorized
    end

    post "/api/session", params: { email: users(:one).email, password: "password123" }, as: :json,
                         headers: via_heroku("203.0.113.7", spoofed: "192.0.2.99")
    assert_response :too_many_requests

    # Someone else behind the same Heroku router isn't blocked
    post "/api/session", params: { email: users(:one).email, password: "password123" }, as: :json,
                         headers: via_heroku("203.0.113.8")
    assert_response :success
  end
end
