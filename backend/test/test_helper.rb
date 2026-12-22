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
    # Every test starts with no requests counted against the rate limits (config/initializers/rack_attack.rb)
    setup { Rack::Attack.cache.store.clear }

    # Every change sends the X-Requested-With header, like the frontend does (see ApplicationController).
    # Pass headers: { "X-Requested-With" => nil } to send one without it.
    %i[post patch put delete].each do |verb|
      define_method(verb) do |path, **options|
        super(path, **options, headers: { "X-Requested-With" => "XMLHttpRequest" }.merge(options[:headers] || {}))
      end
    end

    # Logs in through the real endpoint, so the session cookie is set for the requests that follow
    def sign_in_as(user, password: "password123")
      post "/api/session", params: { email: user.email, password: password }, as: :json
      assert_response :success
    end
  end
end
