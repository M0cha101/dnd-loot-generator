# Someone with an account. The password is stored only as a bcrypt hash (password_digest).
class User < ApplicationRecord
  has_secure_password

  has_many :folders, dependent: :destroy

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, uniqueness: true, length: { maximum: 254 }, # the longest an email address can be
                    format: { with: URI::MailTo::EMAIL_REGEXP, message: "doesn't look like an email address" }
  validates :password, length: { minimum: 8 }, allow_nil: true # nil when saving without changing it
end
