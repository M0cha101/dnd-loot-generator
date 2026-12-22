class SessionsController < ApplicationController
  skip_before_action :require_login, only: [:create, :destroy]

  # Login attempts are rate limited in config/initializers/rack_attack.rb

  # GET /session
  # Who is logged in, so a page reload stays logged in (401 if nobody is)
  def show
    render json: user_json(current_user)
  end

  # POST /session  { email, password }
  def create
    user = User.find_by(email: params[:email].to_s.strip.downcase)
    if user&.authenticate(params[:password].to_s)
      log_in(user)
      render json: user_json(user)
    else
      # Same message either way, so this can't be used to find out which emails have accounts
      render json: { error: "Invalid email or password" }, status: :unauthorized
    end
  end

  # DELETE /session
  def destroy
    reset_session
    head :no_content
  end
end
