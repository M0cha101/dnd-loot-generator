ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end

module ActionDispatch
  class IntegrationTest
    # Every test starts with no login or sign-up attempts counted against it
    setup { ApplicationController::RATE_LIMIT_STORE.clear }

    # Logs in through the real endpoint, so the session cookie is set for the requests that follow
    def sign_in_as(user, password: "password123")
      post "/api/session", params: { email: user.email, password: password }, as: :json
      assert_response :success
    end
  end
end
