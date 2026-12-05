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

  test "unsubscribed owners aren't emailed" do
    owners(:bob).unsubscribe!

    delivery = PostDelivery.new(posts(:published))
    delivery.deliver

    assert_equal 1, delivery.delivered
    assert_equal [["alice@example.com"]], ActionMailer::Base.deliveries.map(&:to)
  end

  test "the delivered email carries the owner's unsubscribe link and headers" do
    owners(:bob).unsubscribe!
    PostDelivery.new(posts(:published)).deliver
    email = ActionMailer::Base.deliveries.last
    url = "http://localhost:3000/subscriptions/#{owners(:alice).generate_token_for(:unsubscribe)}"

    assert_equal "<#{url}>", email["List-Unsubscribe"].value
    assert_equal "List-Unsubscribe=One-Click", email["List-Unsubscribe-Post"].value
    assert_includes email.html_part.decoded, %(href="#{url}")
    assert_includes email.text_part.decoded, "Unsubscribe: #{url}"
  end

  test "with every owner unsubscribed nothing goes out and the post stays unsent" do
    Owner.find_each(&:unsubscribe!)

    assert_no_emails { PostDelivery.new(posts(:published)).deliver }
    assert_nil posts(:published).reload.sent_at
  end

  test "the delivered email has its styles inlined" do
    PostDelivery.new(posts(:published)).deliver
    html = ActionMailer::Base.deliveries.last.html_part.decoded

    assert_match(/<h1[^>]* style="[^"]*font-size/, html)
    assert_no_match(/<link[^>]*stylesheet/, html)
  end
end
