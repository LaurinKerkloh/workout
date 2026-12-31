# Lets an AI client or script act as its user at /mcp and /api. Only a digest is stored, so the token itself can be
# shown just once, right after it was created. SHA-256 is enough for it: unlike a password it can't be guessed.
class ApiToken < ApplicationRecord
  PREFIX = "workout_"
  # last_used_at is only as exact as this, so that not every request writes
  USE_INTERVAL = 1.hour

  belongs_to :user

  # The token itself, nil once the record is loaded from the database
  attr_reader :token

  normalizes :name, with: -> { it.squish }

  validates :name, presence: true, length: {maximum: 100}, uniqueness: {scope: :user_id, case_sensitive: false}

  before_create :generate_token, unless: :token_digest?

  def self.authenticate(token)
    includes(:user).find_by(token_digest: digest(token)) if token.present?
  end

  def self.digest(token) = Digest::SHA256.hexdigest(token)

  def record_use
    update_columns(last_used_at: Time.current) if last_used_at.nil? || last_used_at < USE_INTERVAL.ago
  end

  private

  def generate_token
    @token = PREFIX + SecureRandom.base58(40)
    self.token_digest = self.class.digest(@token)
  end
end
