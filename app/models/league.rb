class League < ApplicationRecord
  validates :name, presence: true

  def self.current
    first!
  end
end
