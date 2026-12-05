require 'test_helper'

class SubscriptionsControllerTest < ActionDispatch::IntegrationTest
  setup { @token = owners(:alice).generate_token_for(:unsubscribe) }

  test "opening the link asks first and changes nothing" do
    get subscription_path(@token)

    assert_response :success
    assert_select "h2", "Stop getting NBANHBL emails?"
    assert_includes response.body, "alice@example.com"
    assert owners(:alice).reload.subscribed?
  end

  test "pressing unsubscribe unsubscribes the owner and offers resubscribe" do
    delete subscription_path(@token)
    follow_redirect!

    assert_not owners(:alice).reload.subscribed?
    assert_select "h2", "You're unsubscribed"
    assert_select "button", "Resubscribe"
  end

  test "resubscribe turns emails back on" do
    owners(:alice).unsubscribe!

    patch subscription_path(@token)
    follow_redirect!

    assert owners(:alice).reload.subscribed?
    assert_select "button", "Unsubscribe"
  end

  test "a mail provider's one-click post unsubscribes without a CSRF token" do
    ActionController::Base.allow_forgery_protection = true

    post subscription_path(@token), params: { "List-Unsubscribe" => "One-Click" }

    assert_response :ok
    assert_not owners(:alice).reload.subscribed?
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  test "resubscribing from the page needs a CSRF token" do
    owners(:alice).unsubscribe!
    ActionController::Base.allow_forgery_protection = true

    assert_raises(ActionController::InvalidAuthenticityToken) { patch subscription_path(@token) }
    assert_not owners(:alice).reload.subscribed?
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  test "a bad token is not found" do
    assert_raises(ActiveRecord::RecordNotFound) { get subscription_path("nope") }
    assert_raises(ActiveRecord::RecordNotFound) { delete subscription_path(@token.reverse) }
    assert owners(:alice).reload.subscribed?
  end

  test "an unsubscribed owner opening the link sees resubscribe" do
    owners(:alice).unsubscribe!

    get subscription_path(@token)

    assert_select "h2", "You're unsubscribed"
    assert_select "button", "Resubscribe"
  end

  test "the page is kept out of search results and referrers" do
    get subscription_path(@token)

    assert_equal "noindex", response.headers["X-Robots-Tag"]
    assert_equal "no-referrer", response.headers["Referrer-Policy"]
  end

  test "unsubscribing works without a CSRF token, since the link is the credential" do
    ActionController::Base.allow_forgery_protection = true

    delete subscription_path(@token)

    assert_redirected_to subscription_path(@token)
    assert_not owners(:alice).reload.subscribed?
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  test "a repeated one-click post keeps the original unsubscribe time" do
    owners(:alice).update!(unsubscribed_at: 2.days.ago)

    assert_no_changes -> { owners(:alice).reload.unsubscribed_at } do
      post subscription_path(@token), params: { "List-Unsubscribe" => "One-Click" }
    end
    assert_response :ok
  end
end
