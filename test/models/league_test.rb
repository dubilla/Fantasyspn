require 'test_helper'

class LeagueTest < ActiveSupport::TestCase
  test "current is the league" do
    assert_equal leagues(:nbanhbl), League.current
  end
end
