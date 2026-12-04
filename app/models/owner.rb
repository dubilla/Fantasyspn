class Owner < ApplicationRecord
  before_validation do
    self.email = email.to_s.strip.downcase.presence
    self.name = name.to_s.strip.presence
    self.team_name = team_name.to_s.strip.presence
  end

  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }

  def self.ordered
    order(Arel.sql("name IS NULL, lower(name), email"))
  end
end
