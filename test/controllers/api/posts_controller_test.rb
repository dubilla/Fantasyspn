require 'test_helper'

class Api::PostsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  TOKEN = "test-drafts-token"

  setup do
    @original_token = ENV["DRAFTS_API_TOKEN"]
    ENV["DRAFTS_API_TOKEN"] = TOKEN
    @original_url_options = ActionMailer::Base.default_url_options
    ActionMailer::Base.default_url_options = { host: "fantasyspn.test", protocol: "https" }
    ActionMailer::Base.deliveries.clear
  end

  teardown do
    ENV["DRAFTS_API_TOKEN"] = @original_token
    ActionMailer::Base.default_url_options = @original_url_options
  end

  test "lists published posts newest first, without drafts or scheduled posts" do
    get api_posts_path, headers: { "Authorization" => "Bearer #{TOKEN}" }

    assert_response :success
    assert_equal [posts(:published), posts(:sent), posts(:last_season_finale)].map(&:id), response.parsed_body.map { |post| post["id"] }
    first = response.parsed_body.first
    assert_equal "Trade Deadline Recap", first["title"]
    assert_equal "Three trades went through.", first["content"]
    assert_equal "2025–26", first["season"]
    assert_equal posts(:published).published_at.to_i, Time.iso8601(first["published_at"]).to_i
  end

  test "honors a limit" do
    get api_posts_path, params: { limit: 2 }, headers: { "Authorization" => "Bearer #{TOKEN}" }

    assert_equal [posts(:published), posts(:sent)].map(&:id), response.parsed_body.map { |post| post["id"] }
  end

  test "caps the limit" do
    51.times { |i| seasons(:this_season).posts.create!(title: "Week #{i} Wrapup", content: "Recap.", published_at: (i + 5).days.ago) }

    get api_posts_path, params: { limit: 500 }, headers: { "Authorization" => "Bearer #{TOKEN}" }

    assert_equal Api::PostsController::MAX_LIMIT, response.parsed_body.size
  end

  test "listing posts rejects a missing token" do
    get api_posts_path

    assert_response :unauthorized
  end

  test "a draft lands unpublished in the current season, marked as drafted by an agent" do
    assert_difference -> { seasons(:this_season).posts.count } do
      create_draft
    end

    assert_response :created
    post = Post.find(response.parsed_body["id"])
    assert_equal "Period 7 Wrapup", post.title
    assert_equal "Hamden lost again.", post.content
    assert_nil post.published_at
    assert post.drafted_by_agent?
    assert post.email_owners?
    assert_nil post.sent_at
    assert_equal "https://fantasyspn.test/admin/posts/#{post.id}", response.parsed_body["admin_url"]
  end

  test "a published_at in the request is ignored" do
    create_draft(published_at: 1.hour.ago.iso8601)

    assert_nil Post.find(response.parsed_body["id"]).published_at
  end

  test "the commissioner is emailed a link to the draft" do
    create_draft

    email = ActionMailer::Base.deliveries.sole
    post = Post.find(response.parsed_body["id"])
    assert_equal ["commish@example.com"], email.to
    assert_equal "Draft ready: Period 7 Wrapup", email.subject
    assert_includes email.text_part.body.to_s, "https://fantasyspn.test/admin/posts/#{post.id}\n"
    assert response.parsed_body["commissioner_emailed"]
  end

  test "no owners are emailed" do
    create_draft

    assert_not_includes ActionMailer::Base.deliveries.flat_map(&:to), "alice@example.com"
  end

  test "the draft is kept when the commissioner email fails" do
    with_failing_delivery_to("commish@example.com") do
      assert_difference -> { Post.count } do
        create_draft
      end
    end

    assert_response :created
    assert_equal false, response.parsed_body["commissioner_emailed"]
  end

  test "every administrator is emailed, and a partial failure is reported" do
    Administrator.create!(email: "assistant@example.com", password: "password")

    with_failing_delivery_to("assistant@example.com") { create_draft }

    assert_equal ["commish@example.com"], ActionMailer::Base.deliveries.flat_map(&:to)
    assert_equal false, response.parsed_body["commissioner_emailed"]
  end

  test "sending the same draft again returns it without a second post or email" do
    create_draft
    first_id = response.parsed_body["id"]

    assert_no_difference -> { Post.count } do
      create_draft
    end

    assert_response :ok
    assert_equal first_id, response.parsed_body["id"]
    assert response.parsed_body["duplicate"]
    assert_equal 1, ActionMailer::Base.deliveries.count
  end

  test "season, label and send fields in the request are ignored" do
    create_draft(season_id: seasons(:last_season).id, drafted_by_agent: false, email_owners: false, sent_at: Time.current.iso8601)

    post = Post.find(response.parsed_body["id"])
    assert_equal seasons(:this_season), post.season
    assert post.drafted_by_agent?
    assert post.email_owners?
    assert_nil post.sent_at
  end

  test "the facts sheet is saved with the draft" do
    facts = { "week" => 7, "matchups" => [{ "winner" => "Alpha", "margin" => 12.5, "away" => { "team" => "Alpha", "score" => 738 } }], "pickups" => [] }

    create_draft(facts: facts)

    assert_response :created
    assert_equal facts, Post.find(response.parsed_body["id"]).facts
  end

  test "a draft without facts has none" do
    create_draft

    assert_response :created
    assert_nil Post.find(response.parsed_body["id"]).facts
  end

  test "facts that aren't an object are refused" do
    ["a string", [1, 2], 7].each do |facts|
      assert_no_difference -> { Post.count } do
        create_draft(facts: facts)
      end

      assert_response :unprocessable_content
      assert_equal ["Facts must be an object"], response.parsed_body["errors"]
    end
  end

  test "sending the same draft again keeps the first facts sheet" do
    create_draft(facts: { "week" => 7 })
    first_id = response.parsed_body["id"]

    create_draft(facts: { "week" => 8 })

    assert_response :ok
    assert_equal first_id, response.parsed_body["id"]
    assert_equal({ "week" => 7 }, Post.find(first_id).facts)
  end

  test "null bytes are stripped from facts" do
    create_draft(facts: { "high_scorer" => { "team" => "Alpha\u0000" } })

    assert_response :created
    assert_equal({ "high_scorer" => { "team" => "Alpha" } }, Post.find(response.parsed_body["id"]).facts)
  end

  test "listing posts leaves out the facts sheet" do
    posts(:published).update!(facts: { "week" => 7 })

    get api_posts_path, headers: { "Authorization" => "Bearer #{TOKEN}" }

    assert response.parsed_body.none? { |post| post.key?("facts") }
  end

  test "null bytes are stripped" do
    create_draft(title: "Period 7\u0000 Wrapup")

    assert_response :created
    assert_equal "Period 7 Wrapup", Post.find(response.parsed_body["id"]).title
  end

  test "a request without a post is refused as missing a parameter" do
    assert_raises(ActionController::ParameterMissing) do
      post api_posts_path, params: { nope: 1 }, headers: { "Authorization" => "Bearer #{TOKEN}" }, as: :json
    end
  end

  test "a wrong or missing token is rejected" do
    [{ "Authorization" => "Bearer nope" }, {}].each do |headers|
      assert_no_difference -> { Post.count } do
        post api_posts_path, params: { post: { title: "x", content: "y" } }, headers: headers, as: :json
      end
      assert_response :unauthorized
    end
  end

  test "an empty bearer token is rejected" do
    post api_posts_path, params: { post: { title: "x", content: "y" } }, headers: { "Authorization" => "Bearer " }, as: :json

    assert_response :unauthorized
  end

  test "every request is rejected when no token is configured" do
    ENV["DRAFTS_API_TOKEN"] = ""

    post api_posts_path, params: { post: { title: "x", content: "y" } }, headers: { "Authorization" => "Bearer " }, as: :json

    assert_response :unauthorized
  end

  test "a draft without a title or content is refused" do
    assert_no_difference -> { Post.count } do
      create_draft(title: "", content: "")
    end

    assert_response :unprocessable_content
    assert_includes response.parsed_body["errors"], "Title can't be blank"
    assert_includes response.parsed_body["errors"], "Content can't be blank"
  end

  test "a draft is refused when there are no seasons" do
    Post.delete_all
    Season.delete_all

    create_draft

    assert_response :unprocessable_content
  end

  private

  class FailingDelivery
    cattr_accessor :failing_to

    def initialize(*) = nil

    def deliver!(mail)
      raise Net::SMTPFatalError, "550 rejected" if mail.to.include?(failing_to)

      ActionMailer::Base.deliveries << mail
    end
  end
  ActionMailer::Base.add_delivery_method :failing_for_test, FailingDelivery

  def with_failing_delivery_to(address)
    FailingDelivery.failing_to = address
    original = ActionMailer::Base.delivery_method
    ActionMailer::Base.delivery_method = :failing_for_test
    yield
  ensure
    ActionMailer::Base.delivery_method = original
  end

  def create_draft(**overrides)
    params = { title: "Period 7 Wrapup", content: "Hamden lost again." }.merge(overrides)
    post api_posts_path, params: { post: params }, headers: { "Authorization" => "Bearer #{TOKEN}" }, as: :json
  end
end
