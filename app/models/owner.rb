class Owner < ApplicationRecord
  scope :with_email, -> { where.not(email: [nil, ""]) }
end
