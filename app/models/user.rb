class User < ApplicationRecord
  MINIMUM_PASSWORD_LENGTH = 8

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :api_tokens, dependent: :destroy
  has_many :workouts, dependent: :destroy

  validates :password, length: {minimum: MINIMUM_PASSWORD_LENGTH}, allow_nil: true
  normalizes :email_address, with: ->(e) { e.strip.downcase }
end
