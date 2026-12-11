require "minitest/autorun"
require_relative "../../script/wrapup/lib/wrapup"

class WrapupExamplePostsTest < Minitest::Test
  def post(title, published_at)
    { "title" => title, "content" => "#{title} body", "published_at" => published_at }
  end

  def test_picks_the_newest_wrapups_before_other_posts
    posts = [
      post("Trade Deadline Recap", "2026-02-10T12:00:00Z"),
      post("Week 3 Wrapup", "2026-01-20T12:00:00Z"),
      post("Week 5 Wrapup", "2026-02-03T12:00:00Z"),
      post("Week 4 Wrapup", "2026-01-27T12:00:00Z"),
      post("Week 2 Wrapup", "2026-01-13T12:00:00Z")
    ]

    assert_equal [["Week 5 Wrapup", "Week 5 Wrapup body"], ["Week 4 Wrapup", "Week 4 Wrapup body"], ["Week 3 Wrapup", "Week 3 Wrapup body"]],
                 Wrapup.example_posts(posts)
  end

  def test_fills_in_with_other_posts_when_there_are_few_wrapups
    posts = [post("Power Rankings", "2026-02-10T12:00:00Z"), post("Week 1 Wrapup", "2026-01-06T12:00:00Z"), post("Draft Recap", "2025-10-20T12:00:00Z")]

    assert_equal ["Week 1 Wrapup", "Power Rankings", "Draft Recap"], Wrapup.example_posts(posts).map(&:first)
  end

  def test_no_posts_means_no_examples
    assert_empty Wrapup.example_posts([])
  end
end
