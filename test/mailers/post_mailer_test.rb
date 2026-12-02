require 'test_helper'

class PostMailerTest < ActionMailer::TestCase
  test "emails the post to a single owner" do
    email = PostMailer.with(post: posts(:published), owner: owners(:alice)).new

    assert_equal ["alice@example.com"], email.to
    assert_nil email.cc
    assert_nil email.bcc
    assert_equal "NBANHBL: Trade Deadline Recap", email.subject
    assert_includes email.html_part.body.to_s, "Three trades went through."
  end
end
