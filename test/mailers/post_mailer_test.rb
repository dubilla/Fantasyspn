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

  test "the subject uses the league name from config" do
    original = Rails.configuration.x.league_name
    Rails.configuration.x.league_name = "Dynasty League"
    email = PostMailer.with(post: posts(:published), owner: owners(:alice)).new

    assert_equal "Dynasty League: Trade Deadline Recap", email.subject
  ensure
    Rails.configuration.x.league_name = original
  end

  test "a test copy goes to the administrator, marked as a test" do
    email = PostMailer.with(post: posts(:draft), administrator: administrators(:commish)).test_copy

    assert_equal ["commish@example.com"], email.to
    assert_equal "[Test] NBANHBL: Half-written draft", email.subject
    assert_includes email.html_part.body.to_s, "Not ready."
  end

  test "markdown is rendered but scripts are stripped" do
    post = Post.new(title: "Sneaky", content: "**Bold** <script>alert(1)</script> <a href=\"javascript:alert(1)\">x</a>")
    email = PostMailer.with(post: post, owner: owners(:alice)).new
    html = email.html_part.body.to_s

    assert_includes html, "<strong>Bold</strong>"
    assert_not_includes html, "<script"
    assert_not_includes html, "javascript:"
  end

  test "tables and underlines from older posts survive sanitizing" do
    post = Post.new(title: "Standings", content: "<table><tr><th colspan=\"2\">Team</th></tr><tr><td>Alpha</td><td>10-2</td></tr></table>\n\n<u>Note</u>")
    html = post.decorate.content_html

    assert_includes html, "<td>Alpha</td>"
    assert_includes html, %(<th colspan="2">)
    assert_includes html, "<u>Note</u>"
  end
end
