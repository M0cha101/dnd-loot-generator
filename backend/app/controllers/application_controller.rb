class ApplicationController < ActionController::API
  include ActionController::Cookies

  # Where login and sign-up attempts are counted (see rate_limit in SessionsController and
  # UsersController). Its own in-memory store, so limits work in every environment, including
  # development and tests, where Rails.cache stores nothing. Counts are per server process.
  RATE_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new

  # Every endpoint needs a logged-in user unless its controller skips this
  before_action :require_login

  private

  # The logged-in user, from the user id kept in the encrypted session cookie (nil if logged out)
  def current_user
    return @current_user if defined?(@current_user)

    @current_user = session[:user_id] && User.find_by(id: session[:user_id])
  end

  def require_login
    render json: { error: "Not logged in" }, status: :unauthorized unless current_user
  end

  def log_in(user)
    reset_session # new session id on login, so an old cookie can't be reused
    session[:user_id] = user.id
    @current_user = user
  end

  # rate_limit's answer when someone tries too often
  def too_many_attempts
    render json: { error: "Too many attempts. Wait a few minutes and try again." }, status: :too_many_requests
  end

  # Only what the frontend needs; never send the password digest
  def user_json(user)
    { id: user.id, email: user.email }
  end
end
