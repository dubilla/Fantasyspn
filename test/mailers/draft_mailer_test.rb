require 'test_helper'

class DraftMailerTest < ActionMailer::TestCase
  test "tells the administrator the draft is ready, with a link to it in the admin" do
    post = posts(:claude_draft)
    email = DraftMailer.with(post: post, administrator: administrators(:commish)).ready

    assert_equal ["commish@example.com"], email.to
    assert_equal "Your wrapup draft is ready to edit: Period 6 Wrapup", email.subject
    assert_includes email.html_part.body.to_s, "http://localhost:3000/admin/posts/#{post.id}\""
    assert_includes email.text_part.body.to_s, "http://localhost:3000/admin/posts/#{post.id}\n"
    assert_not_includes email.html_part.body.to_s, "unsubscribe"
  end
end
