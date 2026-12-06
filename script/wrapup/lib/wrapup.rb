require "date"
require "json"

module Wrapup
  def self.scoring_periods(box)
    box.fetch("schedule").flat_map { |m| %w[home away].flat_map { |side| (m.dig(side, "pointsByScoringPeriod") || {}).keys } }.map(&:to_i).uniq.sort
  end

  def self.latest_final_week(league)
    league.fetch("schedule").select { |m| m["away"] && m["home"] }.group_by { |m| m["matchupPeriodId"] }
          .select { |_, games| games.none? { |m| m["winner"] == "UNDECIDED" } }.keys.max
  end

  def self.ended_yesterday?(league, box)
    latest = league.dig("status", "latestScoringPeriod")
    last = scoring_periods(box).max
    !latest.nil? && !last.nil? && latest - last == 1
  end

  def self.number(value)
    rounded = value.to_f.round(1)
    rounded == rounded.to_i ? rounded.to_i : rounded
  end
end

require_relative "wrapup/espn"
require_relative "wrapup/facts"
require_relative "wrapup/number_check"
require_relative "wrapup/writer"
require_relative "wrapup/drafts_api"
