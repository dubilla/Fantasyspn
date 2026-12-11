require 'test_helper'

class PostsControllerTest < ActionDispatch::IntegrationTest
  test "home lists the current season's published posts, newest first" do
    get root_path

    assert_response :success
    assert_select "h2.season-name", "2025–26"
    titles = css_select("section li a").map(&:text)
    assert_equal ["Trade Deadline Recap", "Week 1 Power Rankings"], titles
  end

  test "home links back to the previous season" do
    get root_path

    assert_select "a.season-nav-previous[href=?]", season_path(seasons(:last_season)), text: "← 2024–25"
    assert_select "a.season-nav-next", false
  end

  test "home says so when there are no seasons" do
    Post.delete_all
    Season.delete_all

    get root_path

    assert_response :success
    assert_select ".season-empty", "No posts yet."
  end

  test "the facts sheet isn't shown to owners" do
    posts(:published).update!(facts: { "high_scorer" => { "team" => "Facts Only Team" } })

    get post_path(posts(:published))

    assert_response :success
    assert_not_includes response.body, "Facts Only Team"
  end

  test "show resizes the header image to fit the page" do
    post = posts(:published)
    post.header_image.attach(io: file_fixture("header.png").open, filename: "header.png", content_type: "image/png")

    get post_path(post)
    get css_select("img.post-header-image").first["src"]
    follow_redirect! while response.redirect?

    assert_response :success
    assert_equal [750, 450], MiniMagick::Image.read(response.body).dimensions
  end

  test "show renders the post's markdown and its season" do
    get post_path(posts(:sent))

    assert_response :success
    assert_select "h2.post-headline", "Week 1 Power Rankings"
    assert_select ".post-body strong", "Team Alpha"
    assert_select ".post-season a[href=?]", season_path(seasons(:this_season)), text: "2025–26"
  end

  test "drafts are not found" do
    assert_raises(ActiveRecord::RecordNotFound) { get post_path(posts(:draft)) }
  end

  test "scheduled posts are not found before their publish time" do
    assert_raises(ActiveRecord::RecordNotFound) { get post_path(posts(:scheduled)) }
  end

  test "health check responds without touching the app" do
    get "/up"

    assert_response :success
    assert_equal "OK", response.body
  end

  test "a post's page renders markdown without scripts" do
    posts(:published).update!(content: "**Bold** <script>alert(1)</script>")
    get post_path(posts(:published))

    assert_select ".post-body strong", "Bold"
    assert_select ".post-body script", false
  end

  test "a post's page shows score blocks as scoreboards and bold lines as headings" do
    posts(:published).update!(content: "```score\nAlpha | 6-0 | 738\nBravo | 5-1 | 718\n```\n\nAlpha held on.\n\n**Power Poll**\n\n1. Alpha")
    get post_path(posts(:published))

    assert_select "table.scoreboard tr.scoreboard-winner td.scoreboard-score", "738"
    assert_select ".post-body h2", "Power Poll"
  end
end
