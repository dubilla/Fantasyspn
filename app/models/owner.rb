class Owner < ApplicationRecord
  before_validation do
    self.email = email.to_s.strip.downcase.presence
    self.name = name.to_s.strip.presence
    self.team_name = team_name.to_s.strip.presence
  end

  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }

  generates_token_for(:unsubscribe) { email }

  scope :subscribed, -> { where(unsubscribed_at: nil) }

  def subscribed?
    unsubscribed_at.nil?
  end

  def unsubscribe!
    update!(unsubscribed_at: Time.current) if subscribed?
  end

  def resubscribe!
    update!(unsubscribed_at: nil)
  end

  def self.ordered
    order(Arel.sql("name IS NULL, lower(name), email"))
  end
end
