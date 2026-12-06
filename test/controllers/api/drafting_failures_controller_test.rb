require 'test_helper'

class Api::DraftingFailuresControllerTest < ActionDispatch::IntegrationTest
  TOKEN = "test-drafts-token"

  setup do
    @original_token = ENV["DRAFTS_API_TOKEN"]
    ENV["DRAFTS_API_TOKEN"] = TOKEN
    ActionMailer::Base.deliveries.clear
  end

  teardown do
    ENV["DRAFTS_API_TOKEN"] = @original_token
  end

  test "the commissioner is emailed what went wrong" do
    report "ESPN returned 401: the ESPN_S2 and ESPN_SWID cookies have probably expired"

    assert_response :created
    assert response.parsed_body["commissioner_emailed"]
    email = ActionMailer::Base.deliveries.sole
    assert_equal ["commish@example.com"], email.to
    assert_match(/\ANo wrapup draft for [A-Z][a-z]{2} \d{1,2}\z/, email.subject)
    assert_includes email.text_part.body.to_s, "the ESPN_S2 and ESPN_SWID cookies have probably expired"
  end

  test "every administrator is emailed" do
    Administrator.create!(email: "assistant@example.com", password: "password")

    report "LLM command timed out after 900 seconds"

    assert_equal ["assistant@example.com", "commish@example.com"], ActionMailer::Base.deliveries.flat_map(&:to).sort
  end

  test "a failed email is reported back" do
    original = ActionMailer::Base.delivery_method
    ActionMailer::Base.delivery_method = :rejecting_for_test
    begin
      report "Week 6 isn't final yet"
    ensure
      ActionMailer::Base.delivery_method = original
    end

    assert_response :created
    assert_equal false, response.parsed_body["commissioner_emailed"]
  end

  test "a long message is cut short" do
    report "x" * 5000

    assert_operator ActionMailer::Base.deliveries.sole.text_part.body.to_s.length, :<, 2500
  end

  test "a blank message is refused" do
    report "  "

    assert_response :unprocessable_content
    assert_empty ActionMailer::Base.deliveries
  end

  test "a request without a failure is refused as missing a parameter" do
    assert_raises(ActionController::ParameterMissing) do
      post api_drafting_failures_path, params: { nope: 1 }, headers: { "Authorization" => "Bearer #{TOKEN}" }, as: :json
    end
  end

  test "a wrong or missing token is rejected" do
    [{ "Authorization" => "Bearer nope" }, {}].each do |headers|
      post api_drafting_failures_path, params: { failure: { message: "x" } }, headers: headers, as: :json
      assert_response :unauthorized
    end
    assert_empty ActionMailer::Base.deliveries
  end

  private

  class RejectingDelivery
    def initialize(*) = nil

    def deliver!(_mail) = raise(Net::SMTPFatalError, "550 rejected")
  end
  ActionMailer::Base.add_delivery_method :rejecting_for_test, RejectingDelivery

  def report(message)
    post api_drafting_failures_path, params: { failure: { message: message } }, headers: { "Authorization" => "Bearer #{TOKEN}" }, as: :json
  end
end
