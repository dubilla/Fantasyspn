require 'test_helper'

class DraftMailerTest < ActionMailer::TestCase
  test "tells the administrator the draft is ready, with a link to it in the admin" do
    post = posts(:agent_draft)
    email = DraftMailer.with(post: post, administrator: administrators(:commish)).ready

    assert_equal ["commish@example.com"], email.to
    assert_equal "Draft ready: Period 6 Wrapup", email.subject
    assert_includes email.html_part.body.to_s, "http://localhost:3000/admin/posts/#{post.id}\""
    assert_includes email.text_part.body.to_s, "http://localhost:3000/admin/posts/#{post.id}\n"
    assert_not_includes email.html_part.body.to_s, "unsubscribe"
  end

  test "tells the administrator the wrapup couldn't be drafted, and why" do
    travel_to Time.zone.local(2026, 12, 7, 9)
    email = DraftMailer.with(message: "Week 6 isn't final yet", administrator: administrators(:commish)).failed

    assert_equal ["commish@example.com"], email.to
    assert_equal "No wrapup draft for Dec 7", email.subject
    assert_includes email.html_part.body.to_s, "<blockquote><p>Week 6 isn't final yet</p></blockquote>"
    assert_includes email.text_part.body.to_s, "Week 6 isn't final yet"
    assert_includes email.text_part.body.to_s, "http://localhost:3000/admin/posts/new"
    assert_includes email.html_part.body.to_s, "script/wrapup/draft"
  end

  test "markup in the failure message is shown as text" do
    message = %(Drafts API returned 500: <a href="http://evil.example">Sign in</a> #<Foo:0x1>)
    html = DraftMailer.with(message: message, administrator: administrators(:commish)).failed.html_part.body.to_s

    assert_not_includes html, %(<a href="http://evil.example">)
    assert_includes html, "&lt;a href="
    assert_includes html, "#&lt;Foo:0x1&gt;"
  end
end
