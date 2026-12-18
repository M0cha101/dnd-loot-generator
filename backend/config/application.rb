require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Backend
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 7.2

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    # Only loads a smaller set of middleware suitable for API only apps.
    # Middleware like session, flash, cookies can be added back manually.
    # Skip views, helpers and assets when generating a new resource.
    config.api_only = true

    # Live AI (Gemini) loot is switched off: every request makes Classic loot, and the
    # Gemini key is never read. Start the server with AI_ENABLED=true to turn it back on
    # (and set VITE_AI_ENABLED=true in the frontend to show the mode switch again).
    config.x.ai_enabled = ENV["AI_ENABLED"] == "true"

    # API-only apps leave out cookies; add them back so logins can use Rails' encrypted session cookie.
    # The frontend runs on another port of localhost, which still counts as the same site, so :lax works.
    # expire_after: a login ends after 2 weeks without using the app (each request pushes it back).
    # The expiry is written inside the encrypted cookie too, so even a copied cookie stops working.
    config.session_store :cookie_store, key: "_loot_session", same_site: :lax, expire_after: 2.weeks
    config.middleware.use ActionDispatch::Cookies
    config.middleware.use config.session_store, config.session_options
  end
end
