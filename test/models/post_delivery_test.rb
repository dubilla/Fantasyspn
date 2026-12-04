require 'test_helper'

class PostDeliveryTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper

  setup { ActionMailer::Base.deliveries.clear }

  test "a post another delivery already claimed sends nothing" do
    PostDelivery.new(posts(:published)).deliver

    assert_no_emails do
      assert_not PostDelivery.new(posts(:published)).deliver
    end
  end

  test "fail fast stops at the first failure and releases the post" do
    attempts = 0
    fail_deliveries(to: ->(_owner) { attempts += 1; true }) do
      delivery = PostDelivery.new(posts(:published))
      assert delivery.deliver(fail_fast: true)
      assert_not delivery.sent?
    end

    assert_equal 1, attempts
    assert_nil posts(:published).reload.sent_at
  end
end
