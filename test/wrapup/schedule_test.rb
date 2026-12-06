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

  def test_no_week_is_waiting_on_espn_when_every_week_before_the_current_one_is_final
    assert_nil Wrapup.unfinalised_week(EspnData.league)
  end

  def test_the_week_before_the_current_one_is_waiting_on_espn_when_it_isnt_final
    league = EspnData.league
    league["status"]["currentMatchupPeriod"] = 4

    assert_equal 3, Wrapup.unfinalised_week(league)
  end

  def test_no_week_is_waiting_on_espn_in_the_offseason
    league = EspnData.league
    league["status"].merge!("currentMatchupPeriod" => 4, "isActive" => false)

    assert_nil Wrapup.unfinalised_week(league)
  end

  def test_utf8_keeps_text_and_replaces_invalid_bytes
    assert_equal "Hamden \uFFFD", Wrapup.utf8("Hamden \xC3".b)
    assert_equal "Café", Wrapup.utf8("Café".b)
    assert_equal Encoding::UTF_8, Wrapup.utf8("x".b).encoding
  end
end
