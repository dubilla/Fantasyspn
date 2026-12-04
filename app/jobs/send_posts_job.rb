class SendPostsJob < ApplicationJob
  class DeliveryFailed < StandardError; end

  queue_as :default

  def perform
    failures = Post.due.flat_map do |post|
      delivery = PostDelivery.new(post)
      delivery.deliver ? delivery.failures : []
    end
    raise DeliveryFailed, failures.join("; ") if failures.any?
  end
end
