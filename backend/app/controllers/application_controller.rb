class ApplicationController < ActionController::API
  include ActionController::Cookies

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

  # Only what the frontend needs; never send the password digest
  def user_json(user)
    { id: user.id, email: user.email }
  end
end
