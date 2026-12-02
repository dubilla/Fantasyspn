require 'test_helper'

class SendPostsJobTest < ActiveJob::TestCase
  include ActionMailer::TestHelper

  setup { ActionMailer::Base.deliveries.clear }

  test "emails a newly published post to each owner separately and marks it sent" do
    assert_emails Owner.count do
      SendPostsJob.perform_now
    end

    recipients = ActionMailer::Base.deliveries.map(&:to)
    assert_equal Owner.pluck(:email).sort.map { |email| [email] }, recipients.sort
    assert_not_nil posts(:published).reload.sent_at
  end

  test "sends each post only once" do
    SendPostsJob.perform_now

    assert_no_emails { SendPostsJob.perform_now }
  end

  test "skips a post another run already claimed" do
    posts(:published).claim_for_sending

    assert_no_emails { SendPostsJob.perform_now }
  end

  test "leaves drafts and scheduled posts alone" do
    SendPostsJob.perform_now

    assert_nil posts(:draft).reload.sent_at
    assert_nil posts(:scheduled).reload.sent_at
  end

  test "doesn't email posts published before the send window" do
    posts(:published).update_column(:published_at, (Post::SEND_WINDOW + 1.minute).ago)

    assert_no_emails { SendPostsJob.perform_now }
    assert_nil posts(:published).reload.sent_at
  end

  test "skips owners without an email address" do
    Owner.create!(email: "")

    assert_emails Owner.where.not(email: "").count do
      SendPostsJob.perform_now
    end
  end

  test "keeps going when one owner's email fails, then reports the failure" do
    fail_deliveries(to: ->(owner) { owner == owners(:alice) }) do
      assert_emails(Owner.count - 1) do
        assert_raises(SendPostsJob::DeliveryFailed) { SendPostsJob.perform_now }
      end
    end

    assert_not_nil posts(:published).reload.sent_at
  end

  test "retries a failed email once" do
    attempts = 0
    fail_deliveries(to: ->(owner) { owner == owners(:alice) && (attempts += 1) == 1 }) do
      assert_emails(Owner.count) { SendPostsJob.perform_now }
    end
  end

  test "releases the post for the next run when no email goes out" do
    fail_deliveries(to: ->(_owner) { true }) do
      assert_raises(SendPostsJob::DeliveryFailed) { SendPostsJob.perform_now }
    end

    assert_nil posts(:published).reload.sent_at
    assert_emails(Owner.count) { SendPostsJob.perform_now }
  end

  private

  def fail_deliveries(to:)
    SendPostsJob.retry_delay = 0
    original = PostMailer.method(:with)
    PostMailer.define_singleton_method(:with) do |params|
      raise Net::SMTPFatalError, "550 rejected" if to.call(params[:owner])
      original.call(params)
    end
    yield
  ensure
    PostMailer.singleton_class.send(:remove_method, :with)
    SendPostsJob.retry_delay = 2.seconds
  end
end
