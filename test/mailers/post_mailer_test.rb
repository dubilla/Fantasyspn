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

  test "the facts sheet isn't emailed" do
    posts(:published).update!(facts: { "high_scorer" => { "team" => "Facts Only Team" } })

    email = PostMailer.with(post: posts(:published), owner: owners(:alice)).new

    assert_not_includes email.html_part.body.to_s, "Facts Only Team"
    assert_not_includes email.text_part.body.to_s, "Facts Only Team"
  end

  test "the subject uses the league's name" do
    leagues(:nbanhbl).update!(name: "Dynasty League")
    email = PostMailer.with(post: posts(:published), owner: owners(:alice)).new

    assert_equal "Dynasty League: Trade Deadline Recap", email.subject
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

  test "each owner's email has their own unsubscribe link and one-click headers" do
    email = PostMailer.with(post: posts(:published), owner: owners(:alice)).new
    url = "http://localhost:3000/subscriptions/#{owners(:alice).generate_token_for(:unsubscribe)}"

    assert_equal "<#{url}>", email["List-Unsubscribe"].value
    assert_equal "List-Unsubscribe=One-Click", email["List-Unsubscribe-Post"].value
    assert_includes email.html_part.body.to_s, %(href="#{url}")
    assert_includes email.text_part.body.to_s, "Unsubscribe: #{url}"
  end

  test "a test copy shows where the unsubscribe link goes, without one" do
    email = PostMailer.with(post: posts(:published), administrator: administrators(:commish)).test_copy

    assert_nil email["List-Unsubscribe"]
    assert_includes email.html_part.body.to_s, "Owners get an unsubscribe link here."
    assert_not_includes email.html_part.body.to_s, "/subscriptions/"
  end

  test "scoreboard classes survive sanitizing" do
    post = Post.new(content: "```score\nAlpha | 700\nBravo | 650\n```\n")

    assert_includes post.decorate.content_html, %(<table class="scoreboard">)
  end

  test "the email opens with the league, season and publish date" do
    post = posts(:published)
    html = PostMailer.with(post: post, owner: owners(:alice)).new.html_part.body.to_s

    assert_includes html, "NBANHBL"
    assert_includes html, post.season.name
    assert_includes html, post.published_at.in_time_zone.strftime("%b %-d, %Y")
    assert_includes html, %(href="http://localhost:3000/posts/#{post.id}")
  end

  test "a draft's test copy has no link to the site's copy" do
    html = PostMailer.with(post: posts(:draft), administrator: administrators(:commish)).test_copy.html_part.body.to_s

    assert_not_includes html, "Read on the site"
    assert_includes html, "Back issues"
  end

  test "score blocks show as scoreboards, and as lines in the plain text" do
    post = Post.new(title: "Week 7", season: seasons(:this_season), content: "```score\nAlpha | 6-0 | 738\nBravo | 5-1 | 718\n```\n\nAlpha held on.")
    email = PostMailer.with(post: post, owner: owners(:alice)).new

    assert_includes email.html_part.body.to_s, "scoreboard-winner"
    assert_includes email.text_part.body.to_s, "Alpha (6-0) 738\nBravo (5-1) 718"
  end
end
