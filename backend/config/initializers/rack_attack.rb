# Rate limits, so one visitor can't guess passwords, mass-create accounts or hammer the server.
# Each limit counts requests from one IP address (logins also per email) and answers 429 past it.
# The numbers leave plenty of room for normal use; a page load makes 2-4 API requests.
class Rack::Attack
  # Its own in-memory store, so limits work the same in production, development and tests, with no
  # add-on. Puma runs a single process (see config/puma.rb), so one dyno keeps one shared count.
  # With 2 or more dynos each would count separately: switch this to a Redis store then.
  cache.store = ActiveSupport::Cache::MemoryStore.new

  # The visitor's real IP. Behind Heroku, every request comes from Heroku's router, which adds the
  # visitor's address to X-Forwarded-For; Rails' remote_ip takes that one and ignores any
  # addresses the visitor put there themselves, so a fake header can't dodge the limits.
  def self.ip(req)
    ActionDispatch::Request.new(req.env).remote_ip
  end

  # The email a login is for, from the JSON body (nil if it's missing or the body isn't JSON)
  def self.login_email(req)
    ActionDispatch::Request.new(req.env).params["email"].to_s.strip.downcase.presence
  rescue ActionDispatch::Http::Parameters::ParseError
    nil
  end

  def self.api?(req) = req.path.start_with?("/api/")

  # Logging in: 10 tries per 3 minutes from one IP, and 20 per hour for one email from anywhere,
  # so a password can't be guessed quickly or slowly
  throttle("logins/ip", limit: 10, period: 3.minutes) { |req| ip(req) if req.post? && req.path == "/api/session" }
  throttle("logins/email", limit: 20, period: 1.hour) { |req| login_email(req) if req.post? && req.path == "/api/session" }

  # Signing up: 5 new accounts per hour from one IP
  throttle("signups/ip", limit: 5, period: 1.hour) { |req| ip(req) if req.post? && req.path == "/api/users" }

  # Generating: 30 rolls a minute, one every 2 seconds for a whole minute
  throttle("generate/ip", limit: 30, period: 1.minute) { |req| ip(req) if req.post? && req.path == "/api/generate" }

  # Everything else in the API: 300 requests per 5 minutes, about 1 a second without a break
  throttle("api/ip", limit: 300, period: 5.minutes) { |req| ip(req) if api?(req) }

  # Past a limit: 429 with a message the app shows, and Retry-After saying how many seconds to wait
  LOGIN_LIMITS = %w[logins/ip logins/email signups/ip].freeze
  self.throttled_responder = lambda do |req|
    match = req.env["rack.attack.match_data"]
    retry_after = match[:period] - (match[:epoch_time] % match[:period])
    message = if LOGIN_LIMITS.include?(req.env["rack.attack.matched"])
      "Too many attempts. Wait a few minutes and try again."
    else
      "You're going a bit fast. Wait a minute and try again."
    end
    [ 429, { "content-type" => "application/json", "retry-after" => retry_after.to_s }, [ { error: message }.to_json ] ]
  end
end
