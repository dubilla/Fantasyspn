require "minitest/autorun"
require_relative "../../script/wrapup/lib/wrapup"
require_relative "espn_data"

class WrapupScheduleTest < Minitest::Test
  def test_latest_final_week_skips_undecided_weeks_and_byes
    assert_equal 2, Wrapup.latest_final_week(EspnData.league)
  end

  def test_latest_final_week_is_nil_before_any_week_finishes
    league = EspnData.league
    league["schedule"].each { |m| m["winner"] = "UNDECIDED" }

    assert_nil Wrapup.latest_final_week(league)
  end

  def test_a_week_ended_yesterday_when_espn_is_one_day_past_it
    league = EspnData.league

    assert Wrapup.ended_yesterday?(league, EspnData.box)

    league["status"]["latestScoringPeriod"] = 11
    refute Wrapup.ended_yesterday?(league, EspnData.box)

    league["status"]["latestScoringPeriod"] = 19
    refute Wrapup.ended_yesterday?(league, EspnData.box)
  end
end
