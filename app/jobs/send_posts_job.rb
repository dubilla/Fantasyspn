class SendPostsJob < ApplicationJob
  class DeliveryFailed < StandardError; end

  queue_as :default

  class_attribute :retry_delay, default: 2.seconds

  def perform
    failures = Post.due.flat_map { |post| send_post(post) }
    raise DeliveryFailed, failures.join("; ") if failures.any?
  end

  private

  def send_post(post)
    return [] unless post.claim_for_sending

    failures = []
    delivered = 0
    Owner.where.not(email: [nil, ""]).find_each do |owner|
      error = deliver(post, owner)
      if error
        failures << "post #{post.id} to owner #{owner.id}: #{error.class}: #{error.message}"
      else
        delivered += 1
      end
    end

    post.update_column(:sent_at, nil) if delivered.zero?
    failures
  end

  def deliver(post, owner)
    attempts = 0
    begin
      attempts += 1
      PostMailer.with(post: post, owner: owner).new.deliver_now
      nil
    rescue StandardError => e
      if attempts < 2
        sleep retry_delay
        retry
      end
      Rails.logger.error("SendPostsJob: post #{post.id} not delivered to owner #{owner.id}: #{e.class}: #{e.message}")
      e
    end
  end
end
