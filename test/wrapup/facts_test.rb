require "minitest/autorun"
require_relative "../../script/wrapup/lib/wrapup"
require_relative "espn_data"

class WrapupFactsTest < Minitest::Test
  def setup
    @facts = EspnData.facts.to_h
  end

  def matchup(team)
    @facts["matchups"].find { |m| m["away"]["team"] == team || m["home"]["team"] == team }
  end

  def test_scores_count_only_active_players
    alpha = matchup("Team Alpha")["away"]

    assert_equal 70, alpha["score"]
    assert_equal 2, alpha["games_played"]
    assert_equal 37, alpha["bench_points"]
  end

  def test_skips_days_espn_scored_zero
    box = EspnData.box
    box["schedule"][0]["away"] = EspnData.side(1).merge("totalPoints" => 40.0, "pointsByScoringPeriod" => { "10" => 40.0, "11" => 0.0 })
    alpha = EspnData.facts(box: box).to_h["matchups"].find { |m| m["away"]["team"] == "Team Alpha" }["away"]

    assert_equal 40, alpha["score"]
    assert_equal 1, alpha["games_played"]
  end

  def test_days_carry_weekdays_from_the_fetch_date
    assert_equal [[1, "2026-11-22", "Sunday"], [2, "2026-11-23", "Monday"]], @facts["days"].map { |d| d.values_at("day", "date", "weekday") }
  end

  def test_running_scores_by_day
    daily = matchup("Team Alpha")["daily"]

    assert_equal [40, 70], daily.map { |d| d["away_running"] }
    assert_equal [20, 77], daily.map { |d| d["home_running"] }
  end

  def test_winner_and_margin
    game = matchup("Team Alpha")

    assert_equal "Team Bravo", game["winner"]
    assert_equal 7, game["margin"]
  end

  def test_pickups_count_executed_adds_with_points_since
    pickup = @facts["pickups"].sole

    assert_equal ["Team Bravo", "Ed Pickup", 2, 22, 1], pickup.values_at("team", "player", "day", "points_this_week", "games_this_week")
    assert_equal 1, matchup("Team Bravo")["home"]["pickups"]
  end

  def test_players_of_the_week_need_three_games
    assert_empty @facts["players_of_the_week"]
  end

  def test_best_single_games
    assert_equal ["Ada Guard", 40, "Sunday"], @facts["best_single_games"].first.values_at("player", "points", "weekday")
  end

  def test_standings_with_all_play_and_luck
    alpha = @facts["standings"].first

    assert_equal ["Team Alpha", "2-0", "GM1 Last"], alpha.values_at("team", "record", "gm")
    assert_equal "5-1", alpha["all_play_record"]
    assert_equal ["Team Alpha", "Charlie 76ers", "Team Bravo", "Team Delta"], @facts["standings"].map { |s| s["team"] }
  end

  def test_next_week
    assert_equal [["Team Alpha", "Charlie 76ers"], ["Team Bravo", "Team Delta"]], @facts["next_week"].map { |m| [m["away"]["team"], m["home"]["team"]] }
  end

  def test_players_who_didnt_play_dont_count_as_games
    delta = matchup("Team Delta")["home"]

    assert_equal 2, delta["games_played"]
    assert_equal ["Gus Small"], delta["top_players"].map { |p| p["player"] }
  end

  def test_byes_are_skipped
    assert_equal 2, @facts["matchups"].size
    assert_equal 2, @facts["next_week"].size
  end

  def test_the_winner_comes_from_espn
    box = EspnData.box
    box["schedule"][0]["winner"] = "TIE"

    assert_equal "tie", EspnData.facts(box: box).to_h["matchups"].find { |m| m["away"]["team"] == "Team Alpha" }["winner"]
  end

  def test_refuses_when_rosters_dont_add_up_to_espn
    box = EspnData.box
    box["schedule"][0]["away"]["totalPoints"] = 999.0

    error = assert_raises(Wrapup::Facts::Error) { EspnData.facts(box: box) }
    assert_match "Team Alpha", error.message
  end
end
