require "test_helper"

class PostMarkdownTest < ActiveSupport::TestCase
  SCORE = "```score\nBeam Us Up, Scottie | 6-0 | 738\nPrincess Unicorn Glitter Force | 5-1 | 718\n```\n"

  test "a score block becomes a scoreboard with the winner marked" do
    html = PostMarkdown.render(SCORE)

    assert_includes html, %(<table class="scoreboard">)
    assert_includes html, %(<tr class="scoreboard-winner scoreboard-divided"><td class="scoreboard-team">Beam Us Up, Scottie <span class="scoreboard-record">6-0</span></td><td class="scoreboard-score">738</td></tr>)
    assert_includes html, %(<tr class="scoreboard-loser"><td class="scoreboard-team">Princess Unicorn Glitter Force)
  end

  test "records are optional and scores can have commas" do
    html = PostMarkdown.render("```score\nAlpha | 1,002\nBravo | 998\n```\n")

    assert_includes html, %(<tr class="scoreboard-winner scoreboard-divided"><td class="scoreboard-team">Alpha</td><td class="scoreboard-score">1,002</td></tr>)
  end

  test "team names are escaped" do
    html = PostMarkdown.render("```score\n<b>Alpha</b> | 700\nBravo | 650\n```\n")

    assert_includes html, "&lt;b&gt;Alpha&lt;/b&gt;"
  end

  test "a score block that doesn't parse stays a code block" do
    html = PostMarkdown.render("```score\nAlpha beat Bravo\n```\n")

    assert_includes html, "<pre><code class=\"score\">Alpha beat Bravo\n</code></pre>"
  end

  test "a paragraph that is all bold becomes a section heading" do
    assert_equal "<h2>The Week Ahead</h2>\n", PostMarkdown.render("**The Week Ahead:**")
    assert_equal "<h2>Week 7 Power Poll</h2>\n", PostMarkdown.render("**Week 7 Power Poll**")
  end

  test "a tie marks no winner" do
    html = PostMarkdown.render("```score\nAlpha | 700\nBravo | 700\n```\n")

    assert_not_includes html, "scoreboard-winner"
    assert_equal 2, html.scan("scoreboard-loser").size
  end

  test "the score block's language is matched in any case, and the last row has no divider" do
    html = PostMarkdown.render("```Score\nAlpha | 700\nBravo | 650\n```\n")

    assert_includes html, %(<tr class="scoreboard-loser"><td class="scoreboard-team">Bravo</td>)
  end

  test "Windows line endings work in both the HTML and the plain text" do
    content = SCORE.gsub("\n", "\r\n") + "\r\n**Awards**\r\n\r\nThen"

    assert_includes PostMarkdown.render(content), "scoreboard-winner"
    assert_includes PostMarkdown.render(content), "<h2>Awards</h2>"
    assert_includes PostMarkdown.plain_text(content), "Beam Us Up, Scottie (6-0) 738\nPrincess Unicorn Glitter Force (5-1) 718"
  end

  test "bold that isn't a section heading stays bold" do
    assert_includes PostMarkdown.render("**Trade deadline is Friday at noon.**"), "<p><strong>"
    assert_includes PostMarkdown.render("- **Alpha**\n\n- **Bravo**"), "<li><p><strong>Alpha</strong></p></li>"
    assert_includes PostMarkdown.render("> **Alpha**"), "<blockquote>\n<p><strong>Alpha</strong></p>"
    assert_not_includes PostMarkdown.render("**:**"), "<h2>"
    assert_not_includes PostMarkdown.render("**#{"Long " * 15}**"), "<h2>"
  end

  test "bold inside a paragraph stays bold" do
    assert_equal "<p><strong>Alpha</strong> beat <strong>Bravo</strong></p>\n", PostMarkdown.render("**Alpha** beat **Bravo**")
    assert_equal "<p><strong>Alpha</strong> won.</p>\n", PostMarkdown.render("**Alpha** won.")
  end

  test "plain text writes a score block as lines" do
    assert_equal "Beam Us Up, Scottie (6-0) 738\nPrincess Unicorn Glitter Force (5-1) 718\n\nThen", PostMarkdown.plain_text("#{SCORE}\nThen")
  end
end
