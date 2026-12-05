class Post < ApplicationRecord
  SEND_WINDOW = 24.hours

  belongs_to :season

  validates :title, :content, presence: true, if: :drafted_by_claude?

  scope :published, -> { where("published_at <= ?", Time.current) }
  scope :unsent, -> { where(sent_at: nil) }
  scope :sendable, -> { published.unsent }
  scope :due, -> { sendable.where(email_owners: true).where("published_at > ?", SEND_WINDOW.ago) }

  has_one_attached :header_image

  def claim_for_sending(from: Post.due)
    from.where(id: id).update_all(sent_at: Time.current) == 1
  end

  def email_status
    if sent_at
      :sent
    elsif !email_owners?
      :site_only
    elsif published_at.nil? || published_at.future?
      :on_publish
    elsif past_send_window?
      :not_sent
    else
      :sending_soon
    end
  end

  def past_send_window?
    published_at.present? && published_at <= SEND_WINDOW.ago
  end
end
