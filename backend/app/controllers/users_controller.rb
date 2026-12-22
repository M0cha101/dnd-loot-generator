class UsersController < ApplicationController
  skip_before_action :require_login

  # Sign-ups are rate limited in config/initializers/rack_attack.rb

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
  rescue ActiveRecord::RecordNotUnique
    # Two sign-ups with the same email at the same moment: both pass the uniqueness check,
    # then the database's unique index stops the second one
    render json: { email: ["has already been taken"] }, status: :unprocessable_entity
  end

  private

  def user_params
    params.require(:user).permit(:email, :password)
  end
end
