class ApplicationController < ActionController::API
  include ActionController::Cookies

  # Changes (POST, PATCH, PUT, DELETE) must carry the X-Requested-With header the frontend sends.
  # Browsers won't let another site add a custom header without CORS permission (only localhost
  # has it), so a forged form or script on another site can't make changes as the logged-in user.
  # The SameSite=Lax session cookie already blocks that; this keeps it blocked if that ever changes.
  before_action :require_requested_with_header, unless: -> { request.get? || request.head? }

  # Every endpoint needs a logged-in user unless its controller skips this
  before_action :require_login

  private

  # The logged-in user, from the user id kept in the encrypted session cookie (nil if logged out)
  def current_user
    return @current_user if defined?(@current_user)

    @current_user = session[:user_id] && User.find_by(id: session[:user_id])
  end

  def require_requested_with_header
    return if request.headers["X-Requested-With"].present?

    render json: { error: "Missing X-Requested-With header" }, status: :forbidden
  end

  def require_login
    render json: { error: "Not logged in" }, status: :unauthorized unless current_user
  end

  def log_in(user)
    reset_session # new session id on login, so an old cookie can't be reused
    session[:user_id] = user.id
    @current_user = user
  end

  # Only what the frontend needs; never send the password digest
  def user_json(user)
    { id: user.id, email: user.email }
  end
end
