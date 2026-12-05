class PostDelivery
  class_attribute :retry_delay, default: 2.seconds

  attr_reader :delivered, :failures, :failed_owners

  def initialize(post)
    @post = post
    @delivered = 0
    @failures = []
    @failed_owners = []
  end

  # Claims the post from the given scope, then emails each owner. Returns false when
  # the post isn't in that scope or another run already claimed it.
  #
  # fail_fast skips retries and stops at the first failure if nothing has gone out yet,
  # so a web request doesn't hang on an unreachable mail server.
  def deliver(from: Post.due, fail_fast: false)
    return false unless @post.claim_for_sending(from: from)

    begin
      Owner.subscribed.find_each do |owner|
        error = deliver_to(owner, retries: fail_fast ? 0 : 1)
        if error
          @failures << "post #{@post.id} to owner #{owner.id}: #{error.class}: #{error.message}"
          @failed_owners << owner
          break if fail_fast && delivered.zero?
        else
          @delivered += 1
        end
      end
    ensure
      @post.update_column(:sent_at, nil) if delivered.zero?
    end
    true
  end

  def sent?
    delivered.positive?
  end

  private

  def deliver_to(owner, retries:)
    attempts = 0
    begin
      attempts += 1
      PostMailer.with(post: @post, owner: owner).new.deliver_now
      nil
    rescue StandardError => e
      if attempts <= retries
        sleep retry_delay
        retry
      end
      Rails.logger.error("PostDelivery: post #{@post.id} not delivered to owner #{owner.id}: #{e.class}: #{e.message}")
      e
    end
  end
end
