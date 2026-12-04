require 'test_helper'

class AdminTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  setup { ActionMailer::Base.deliveries.clear }

  test "admin requires sign in" do
    get "/admin/posts"

    assert_redirected_to "/admin/login"
  end

  test "commissioner signs in and sees posts" do
    sign_in
    get "/admin/posts"

    assert_response :success
    assert_includes response.body, "Trade Deadline Recap"
  end

  test "wrong password is rejected" do
    post "/admin/login", params: { user: { email: "commish@example.com", password: "nope" } }
    get "/admin/posts"

    assert_redirected_to "/admin/login"
  end

  test "posts can be filtered by season" do
    sign_in
    get "/admin/posts", params: { season_id: seasons(:last_season).id }

    assert_response :success
    assert_includes response.body, "Champion Crowned"
    assert_not_includes response.body, "Trade Deadline Recap"
    assert_select "ul.nav-pills a.nav-link.active", "2024–25"
  end

  test "sorting keeps the season filter" do
    sign_in
    get "/admin/posts", params: { season_id: seasons(:last_season).id }

    assert_select "th a[href*=?]", "season_id=#{seasons(:last_season).id}"
  end

  test "new post defaults to the current season" do
    sign_in
    get "/admin/posts/new"

    assert_response :success
    assert_select "select[name='post[season_id]'] option[selected]", "2025–26"
  end

  test "commissioner creates a post in a season" do
    sign_in

    assert_difference -> { seasons(:last_season).posts.count } do
      post "/admin/posts", params: { post: { title: "Late recap", season_id: seasons(:last_season).id, content: "Hi" } }
    end
  end

  test "commissioner adds a season" do
    sign_in

    assert_difference -> { Season.count } do
      post "/admin/seasons", params: { season: { name: "2026–27", start_year: 2026 } }
    end
    assert_equal "2026–27", Season.current.name
  end

  test "publishing a post now emails owners on save" do
    sign_in

    assert_emails Owner.count do
      post "/admin/posts", params: { post: { title: "Waiver wire", season_id: seasons(:this_season).id, content: "Hi", published_at: 1.minute.ago, email_owners: "1" } }
    end
    assert_not_nil Post.find_by!(title: "Waiver wire").sent_at
    follow_redirect!
    assert_includes response.body, "Sent to #{Owner.count} owners"
  end

  test "a site-only post publishes without emailing" do
    sign_in

    assert_no_emails do
      post "/admin/posts", params: { post: { title: "Quiet note", season_id: seasons(:this_season).id, content: "Hi", published_at: 1.minute.ago, email_owners: "0" } }
    end
    assert_nil Post.find_by!(title: "Quiet note").sent_at
  end

  test "a scheduled post waits for its publish time" do
    sign_in

    assert_no_emails do
      post "/admin/posts", params: { post: { title: "Later", season_id: seasons(:this_season).id, content: "Hi", published_at: 1.day.from_now, email_owners: "1" } }
    end
  end

  test "editing an emailed post doesn't send it again" do
    sign_in

    assert_no_emails do
      patch "/admin/posts/#{posts(:sent).id}", params: { post: { title: "Week 1 Power Rankings (updated)" } }
    end
  end

  test "commissioner emails an unsent post from the admin" do
    posts(:published).update!(email_owners: false, published_at: 3.days.ago)
    sign_in

    assert_emails Owner.count do
      post "/admin/posts/#{posts(:published).id}/email"
    end
    assert_not_nil posts(:published).reload.sent_at
  end

  test "an emailed post can't be emailed again" do
    sign_in

    assert_no_emails do
      post "/admin/posts/#{posts(:sent).id}/email"
    end
    follow_redirect!
    assert_includes response.body, "already been emailed"
  end

  test "post list shows each post's email status" do
    posts(:published).update!(email_owners: false)
    Post.create!(title: "Fresh", season: seasons(:this_season), published_at: 1.hour.ago)
    sign_in
    get "/admin/posts"

    assert_select ".badge", text: /\ASent /
    assert_select ".badge", text: "Site only"
    assert_select ".badge", text: "On publish"
    assert_select ".badge", text: "Sending soon"
  end

  test "publishing a draft emails owners" do
    sign_in

    assert_emails Owner.count do
      patch "/admin/posts/#{posts(:draft).id}", params: { post: { published_at: 1.minute.ago } }
    end
    follow_redirect!
    assert_includes response.body, "Sent to #{Owner.count} owners"
  end

  test "a save that fails validation sends nothing" do
    sign_in

    assert_no_emails do
      patch "/admin/posts/#{posts(:published).id}", params: { post: { season_id: "" } }
    end
    assert_response :unprocessable_content
    assert_nil posts(:published).reload.sent_at
  end

  test "saving a site-only post doesn't email it, ticking the box does" do
    posts(:published).update!(email_owners: false)
    sign_in

    assert_no_emails do
      patch "/admin/posts/#{posts(:published).id}", params: { post: { title: "Tweaked" } }
    end
    assert_emails Owner.count do
      patch "/admin/posts/#{posts(:published).id}", params: { post: { email_owners: "1" } }
    end
  end

  test "drafts and scheduled posts can't be emailed early" do
    sign_in

    assert_no_emails do
      post "/admin/posts/#{posts(:draft).id}/email"
      post "/admin/posts/#{posts(:scheduled).id}/email"
    end
  end

  test "a partial failure names the owners who weren't reached" do
    sign_in

    last_owner = Owner.order(:id).last
    fail_deliveries(to: ->(owner) { owner == last_owner }) do
      post "/admin/posts/#{posts(:published).id}/email"
    end
    follow_redirect!
    assert_includes response.body, "Couldn&#39;t reach #{last_owner.email}"
    assert_not_nil posts(:published).reload.sent_at
  end

  test "when the email service is down nothing is marked sent" do
    sign_in

    fail_deliveries(to: ->(_owner) { true }) do
      post "/admin/posts/#{posts(:published).id}/email"
    end
    follow_redirect!
    assert_includes response.body, "nothing went out"
    assert_nil posts(:published).reload.sent_at
  end

  test "emailing with no owners says so" do
    Owner.delete_all
    sign_in

    post "/admin/posts/#{posts(:published).id}/email"
    follow_redirect!
    assert_includes response.body, "There are no owners to email yet"
  end

  test "posts past the send window don't offer the publish checkbox" do
    posts(:published).update!(published_at: 3.days.ago)
    sign_in
    get "/admin/posts/#{posts(:published).id}"

    assert_select "input[type=checkbox][name='post[email_owners]']", count: 0
    assert_select "a", "Email owners now"
  end

  test "a published unsent post warns that saving sends it" do
    sign_in
    get "/admin/posts/#{posts(:published).id}"

    assert_select ".form-text", "When checked, saving emails owners now."
  end

  test "an unsent published post offers to email owners" do
    sign_in
    get "/admin/posts/#{posts(:published).id}"

    assert_select "a[data-method=post][href=?]", "/admin/posts/#{posts(:published).id}/email", "Email owners now"
  end

  test "signing in lands on posts" do
    post "/admin/login", params: { user: { email: "commish@example.com", password: "password" } }
    follow_redirect!

    assert_redirected_to "/admin/posts"
  end

  test "commissioner sees owners with their teams" do
    sign_in
    get "/admin/owners"

    assert_response :success
    assert_select "td", "Alice Abbott"
    assert_select "td", "Team Bravo"
    assert_select "td", "alice@example.com"
  end

  test "commissioner adds an owner" do
    sign_in

    assert_difference -> { Owner.count } do
      post "/admin/owners", params: { owner: { email: " Carol@Example.com ", name: "Carol Chen", team_name: "Team Charlie" } }
    end
    owner = Owner.find_by!(email: "carol@example.com")
    assert_equal ["Carol Chen", "Team Charlie"], [owner.name, owner.team_name]
  end

  test "adding an owner with an email already on the list is refused" do
    sign_in

    assert_no_difference -> { Owner.count } do
      post "/admin/owners", params: { owner: { email: "ALICE@example.com" } }
    end
    assert_includes response.body, "has already been taken"
  end

  test "commissioner edits an owner" do
    sign_in
    patch "/admin/owners/#{owners(:bob).id}", params: { owner: { team_name: "Bob's Bombers" } }

    assert_equal "Bob's Bombers", owners(:bob).reload.team_name
  end

  test "an owner can't be changed to another owner's email" do
    sign_in
    patch "/admin/owners/#{owners(:bob).id}", params: { owner: { email: "alice@example.com" } }

    assert_response :unprocessable_content
    assert_equal "bob@example.com", owners(:bob).reload.email
  end

  test "an owner with no name or team shows blanks, not placeholders" do
    Owner.create!(email: "nameless@example.com")
    sign_in
    get "/admin/owners"

    assert_not_includes response.body, "None"
  end

  test "commissioner removes an owner, who stops getting posts" do
    sign_in

    assert_difference -> { Owner.count }, -1 do
      delete "/admin/owners/#{owners(:bob).id}"
    end
    assert_emails 1 do
      post "/admin/posts/#{posts(:published).id}/email"
    end
    assert_equal ["alice@example.com"], ActionMailer::Base.deliveries.last.to
  end

  private

  def sign_in
    post "/admin/login", params: { user: { email: "commish@example.com", password: "password" } }
    follow_redirect!
  end
end
