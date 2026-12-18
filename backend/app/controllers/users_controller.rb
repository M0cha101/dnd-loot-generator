class UsersController < ApplicationController
  skip_before_action :require_login

  # POST /users  { user: { email, password } }
  # Creates the account and logs straight in
  def create
    user = User.new(user_params)
    if user.save
      log_in(user)
      render json: user_json(user), status: :created
    else
      render json: user.errors, status: :unprocessable_entity
    end
  end

  private

  def user_params
    params.require(:user).permit(:email, :password)
  end
end
