require 'test_helper'

class PostTest < ActiveSupport::TestCase
  test "requires a season" do
    post = Post.new(title: "No season")

    assert_not post.valid?
    assert post.errors.added?(:season, :blank)
  end

  test "email status reflects whether and when the post goes to owners" do
    assert_equal :sent, posts(:sent).email_status
    assert_equal :sending_soon, posts(:published).email_status
    assert_equal :on_publish, posts(:scheduled).email_status
    assert_equal :on_publish, posts(:draft).email_status

    posts(:published).email_owners = false
    assert_equal :site_only, posts(:published).email_status

    posts(:published).email_owners = true
    posts(:published).published_at = (Post::SEND_WINDOW + 1.minute).ago
    assert_equal :not_sent, posts(:published).email_status
  end

  test "sent times show the year only when it isn't this year" do
    assert_no_match(/#{Time.current.year}/, Time.current.to_fs(:email_sent))
    assert_match(/, #{Time.current.year - 1},/, 1.year.ago.to_fs(:email_sent))
  end

  test "a draft written by an agent needs a title and content" do
    post = posts(:agent_draft)
    post.title = ""
    post.content = ""

    assert_not post.valid?
    assert_includes post.errors[:title], "can't be blank"
    assert_includes post.errors[:content], "can't be blank"
  end

  test "a hand-written post can be saved without a title" do
    assert posts(:draft).update(title: "")
  end
end
