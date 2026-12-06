require "minitest/autorun"
require_relative "../../script/wrapup/lib/wrapup"
require_relative "espn_data"

class WrapupNumberCheckTest < Minitest::Test
  def setup
    @check = Wrapup::NumberCheck.new(EspnData.facts.to_h, fixed_text: 'Wilt "20,000 Women" Chamberlain')
  end

  def test_numbers_from_the_facts_pass
    assert_empty @check.unverified("Team Bravo (1-1) beat Team Alpha 77-70 by 7, with Ada Guard's 40 on Sunday and 37 left on the bench.")
  end

  def test_negative_facts_match_without_their_sign
    luck = EspnData.facts.to_h["standings"].map { |s| s["luck"] }.find(&:negative?)

    assert_empty @check.unverified("a luck index of #{luck}")
  end

  def test_invented_numbers_are_flagged
    assert_equal %w[1234 81], @check.unverified("Team Alpha scored 1,234 points and Ada Guard had 81.")
  end

  def test_trailing_zeros_match
    assert_empty @check.unverified("Team Alpha scored 70.0 and 70.00")
  end

  def test_rounded_decimals_dont_pass
    assert_equal ["21"], Wrapup::NumberCheck.new({ "ppg" => 20.5 }).unverified("20.5 ppg, about 21")
  end

  def test_digits_in_team_names_are_ignored
    assert_empty @check.unverified("Charlie 76ers won.")
  end

  def test_small_counts_ordinals_and_fixed_text_pass
    assert_empty @check.unverified("1. Team Alpha (+1)\n2nd place, 3 games, Wilt \"20,000 Women\" Chamberlain")
  end

  def test_nicknames_in_the_guide_are_allowed_however_they_are_formatted
    guide = <<~GUIDE
      - **The Wilt "20,000 Women" Chamberlain Award**: Team - 847 points
      - Frame scores: "a 42 point day"
    GUIDE

    assert_equal 'Wilt "20,000 Women" C', Wrapup::NumberCheck.nicknames(guide)
  end
end
