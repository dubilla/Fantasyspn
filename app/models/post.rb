class Post < ApplicationRecord
  SEND_WINDOW = 24.hours

  belongs_to :season

  scope :published, -> { where("published_at <= ?", Time.current) }
  scope :unsent, -> { where(sent_at: nil) }
  scope :due, -> { published.unsent.where("published_at > ?", SEND_WINDOW.ago) }

  has_one_attached :header_image

  def claim_for_sending
    Post.due.where(id: id).update_all(sent_at: Time.current) == 1
  end
end
