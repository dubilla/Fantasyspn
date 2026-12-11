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

  test "drafts written by an agent are labelled in the list and the editor" do
    sign_in
    get "/admin/posts"

    assert_select "tr", text: /Period 6 Wrapup\s*Agent draft/
    assert_select "tr", text: /Trade Deadline Recap\s*Agent draft/, count: 0

    get "/admin/posts/#{posts(:agent_draft).id}"

    assert_includes response.body, "Agent draft"

    get "/admin/posts/#{posts(:published).id}"

    assert_not_includes response.body, "Agent draft"
  end

  test "an agent draft shows its facts sheet beside the editor" do
    posts(:agent_draft).update!(facts: {
      "week" => 6,
      "matchups" => [{ "away" => { "team" => "Beam Us Up, Scottie", "score" => 738.5, "top_players" => [{ "player" => "Nikola Jokic", "points" => 212 }] },
                       "home" => { "team" => "Hamden", "score" => 690 }, "winner" => "Beam Us Up, Scottie", "margin" => 48.5 }],
      "bench_points" => [{ "team" => "Hamden", "points" => 61.5 }],
      "pickups" => [],
      "new_key" => { "notes" => ["first", "second"] }
    })
    sign_in

    get "/admin/posts/#{posts(:agent_draft).id}"

    assert_select ".row .facts-sheet" do
      assert_select "summary", text: "Facts sheet"
      assert_select "dt", text: "Week"
      assert_select "dd", text: "6"
      assert_select ".facts-section > summary", text: "Matchups"
      assert_select "dd", text: "738.5"
      assert_select "summary", text: "Top players (1)"
      assert_select "td", text: "Nikola Jokic"
      assert_select ".facts-section > summary", text: "Bench points"
      assert_select "th", text: "Points"
      assert_select "td", text: "61.5"
      assert_select ".facts-section", text: /Pickups\s*None/
      assert_select "dd", text: "first, second"
    end
    assert_select "textarea[name='post[content]']"
  end

  test "posts without facts show no facts sheet" do
    sign_in

    get "/admin/posts/#{posts(:agent_draft).id}"

    assert_select ".facts-sheet", count: 0
    assert_select "textarea[name='post[content]']"
  end

  test "saving a post from the admin keeps its facts sheet" do
    posts(:agent_draft).update!(facts: { "week" => 6 })
    sign_in

    patch "/admin/posts/#{posts(:agent_draft).id}", params: { post: { title: "Week 6 Wrapup", content: "Edited.", facts: { "week" => 9 } } }

    assert_equal "Edited.", posts(:agent_draft).reload.content
    assert_equal({ "week" => 6 }, posts(:agent_draft).facts)
  end

  test "commissioner edits the league's wrapup guide" do
    sign_in
    get "/admin/league"

    assert_response :success
    assert_includes response.body, "Three featured games, then everyone else."

    assert_not_includes response.body, "Delete"

    patch "/admin/league", params: { league: { name: "NBANHBL", wrapup_guide: "Lead with Sunday." } }

    assert_redirected_to "/admin/league"
    assert_equal "Lead with Sunday.", leagues(:nbanhbl).reload.wrapup_guide
  end

  test "the league can't be added or deleted from the admin" do
    sign_in

    assert_raises(ActionController::RoutingError) { post "/admin/league", params: { league: { name: "Second League" } } }
    assert_raises(ActionController::RoutingError) { delete "/admin/league" }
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

  test "publishing a draft from the editor shows the send result on the same page" do
    sign_in

    assert_emails Owner.count do
      patch "/admin/posts/#{posts(:draft).id}", params: { post: { published_at: 1.minute.ago } }, as: :turbo_stream
    end
    assert_includes response.body, "Sent to #{Owner.count} owners"

    get "/admin/posts"
    assert_not_includes response.body, "Sent to #{Owner.count} owners"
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

    assert_select "a[data-turbo-method=post][data-turbo-confirm][href=?]", "/admin/posts/#{posts(:published).id}/email", "Email owners now"
    assert_select "input[type=checkbox][name='post[email_owners]']", count: 1
  end

  test "a draft offers the publish checkbox once" do
    sign_in
    get "/admin/posts/#{posts(:draft).id}"

    assert_select "input[type=checkbox][name='post[email_owners]']", count: 1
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
      delete "/admin/owners/#{owners(:bob).id}", headers: { "Referer" => "http://www.example.com/admin/owners" }
    end
    assert_emails 1 do
      post "/admin/posts/#{posts(:published).id}/email"
    end
    assert_equal ["alice@example.com"], ActionMailer::Base.deliveries.last.to
  end

  test "commissioner previews a draft's email" do
    sign_in
    get "/admin/posts/#{posts(:draft).id}/preview"

    assert_response :success
    assert_select ".email-preview-subject", "NBANHBL: Half-written draft"
    assert_select "iframe[srcdoc*=?]", "Not ready."
  end

  test "the preview doesn't carry a real owner's unsubscribe link" do
    sign_in
    get "/admin/posts/#{posts(:draft).id}/preview"

    assert_select "iframe[srcdoc*=?]", "Owners get an unsubscribe link here."
    assert_not_includes response.body, "/subscriptions/"
  end

  test "an emailed post can still be previewed" do
    sign_in
    get "/admin/posts/#{posts(:sent).id}/preview"

    assert_response :success
    assert_select "iframe[srcdoc*=?]", "Team Alpha</strong>"
  end

  test "a saved post links to its preview and test send" do
    sign_in
    get "/admin/posts/#{posts(:published).id}"

    assert_select "a[href=?]", "/admin/posts/#{posts(:published).id}/preview", "Preview email"
    assert_select "a[data-turbo-method=post][data-turbo-confirm][href=?]", "/admin/posts/#{posts(:published).id}/test_email", "Send test to me"
  end

  test "a new post has nothing to preview yet" do
    sign_in
    get "/admin/posts/new"

    assert_select "a", text: "Preview email", count: 0
  end

  test "commissioner sends a test to themselves without marking the post sent" do
    sign_in

    assert_emails 1 do
      post "/admin/posts/#{posts(:draft).id}/test_email"
    end
    email = ActionMailer::Base.deliveries.last
    assert_equal ["commish@example.com"], email.to
    assert_equal "[Test] NBANHBL: Half-written draft", email.subject
    assert_nil posts(:draft).reload.sent_at
    follow_redirect!
    assert_includes response.body, "Sent a test to commish@example.com"
  end

  test "a failed test send says so" do
    sign_in

    with_failing_delivery do
      post "/admin/posts/#{posts(:published).id}/test_email"
    end
    follow_redirect!
    assert_includes response.body, "Couldn&#39;t reach the email service"
  end

  test "preview and test send need a signed-in commissioner" do
    get "/admin/posts/#{posts(:draft).id}/preview"
    assert_redirected_to "/admin/login"

    assert_no_emails do
      post "/admin/posts/#{posts(:draft).id}/test_email"
    end
    assert_redirected_to "/admin/login"
  end

  test "the preview is sandboxed and styles are inlined like the sent email" do
    sign_in
    get "/admin/posts/#{posts(:draft).id}/preview"

    assert_select "iframe[sandbox='']"
    srcdoc = css_select("iframe").first["srcdoc"]
    assert_not_includes srcdoc, "<link"
    assert_includes srcdoc, "style="
  end

  test "post content can't break out of the preview frame" do
    posts(:draft).update!(title: %(Say "hi" <b>now</b>), content: %("></iframe><script>alert(1)</script>))
    sign_in
    get "/admin/posts/#{posts(:draft).id}/preview"

    assert_select "iframe", count: 1
    assert_select "script", text: /alert/, count: 0
    assert_not_includes css_select("iframe").first["srcdoc"], "<script"
  end

  test "an empty post with no owners can still be previewed" do
    Owner.delete_all
    posts(:draft).update!(content: nil)
    sign_in
    get "/admin/posts/#{posts(:draft).id}/preview"

    assert_response :success
  end

  test "a post with a header image previews it" do
    posts(:draft).header_image.attach(io: file_fixture("header.png").open, filename: "header.png", content_type: "image/png")
    sign_in
    get "/admin/posts/#{posts(:draft).id}/preview"

    assert_select "iframe[srcdoc*=?]", "<img"
  end

  private

  class FailingDelivery
    def initialize(_settings); end

    def deliver!(_mail)
      raise Net::SMTPFatalError, "550 rejected"
    end
  end
  ActionMailer::Base.add_delivery_method :failing, FailingDelivery

  def with_failing_delivery
    original = PostMailer.delivery_method
    PostMailer.delivery_method = :failing
    yield
  ensure
    PostMailer.delivery_method = original
  end

  test "owners show whether they get emails" do
    owners(:bob).update!(unsubscribed_at: Time.zone.local(Date.current.year, 1, 15, 12))
    sign_in
    get "/admin/owners"

    assert_select "td", /Subscribed/
    assert_select "td", /Unsubscribed Jan 15/
  end

  test "commissioner resubscribes an owner" do
    owners(:bob).unsubscribe!
    sign_in
    get "/admin/owners/#{owners(:bob).id}"
    assert_select "a[data-turbo-method=post][data-turbo-confirm]", "Resubscribe"

    post "/admin/owners/#{owners(:bob).id}/resubscribe"
    follow_redirect!

    assert owners(:bob).reload.subscribed?
    assert_includes response.body, "Posts will be emailed to bob@example.com again."
    assert_select "a", { text: "Resubscribe", count: 0 }
  end

  test "commissioner unsubscribes an owner who asked by email" do
    sign_in
    get "/admin/owners/#{owners(:bob).id}"
    assert_select "a[data-turbo-method=post][data-turbo-confirm=?]", "Stop emailing posts to bob@example.com? Only do this if they asked.", "Unsubscribe"
    assert_select "a", { text: "Resubscribe", count: 0 }

    post "/admin/owners/#{owners(:bob).id}/unsubscribe"
    follow_redirect!

    assert_not owners(:bob).reload.subscribed?
    assert_includes response.body, "Posts won&#39;t be emailed to bob@example.com."
    assert_select "a", { text: "Unsubscribe", count: 0 }
    assert_select "a", "Resubscribe"

    get "/admin/owners"
    assert_select "td", /Unsubscribed #{Date.current.to_fs(:short_date)}/

    post "/admin/posts/#{posts(:published).id}/email"
    recipients = ActionMailer::Base.deliveries.flat_map(&:to)
    assert_includes recipients, "alice@example.com"
    assert_not_includes recipients, "bob@example.com"
  end

  test "new owner form offers neither unsubscribe nor resubscribe" do
    sign_in
    get "/admin/owners/new"

    assert_select "a", { text: "Unsubscribe", count: 0 }
    assert_select "a", { text: "Resubscribe", count: 0 }
  end

  test "emailing when every owner has unsubscribed says so" do
    Owner.find_each(&:unsubscribe!)
    sign_in

    post "/admin/posts/#{posts(:published).id}/email"
    follow_redirect!
    assert_includes response.body, "Every owner has unsubscribed."
  end

  test "the post editor loads the markdown editor" do
    sign_in
    get "/admin/posts/#{posts(:published).id}"

    assert_select "textarea.simplemde"
    assert_select "script[src*='simplemde/simplemde']"
    nonce = response.headers["Content-Security-Policy-Report-Only"][/'nonce-([^']+)'/, 1]
    assert_select "script[nonce=?]", nonce, text: /Trestle.SimpleMDE =/
    assert_select "link[rel=stylesheet][href*='simplemde/simplemde']"
  end

  def sign_in
    post "/admin/login", params: { user: { email: "commish@example.com", password: "password" } }
    follow_redirect!
  end
end
