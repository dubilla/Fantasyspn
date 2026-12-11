require "date"
require "json"

module Wrapup
  def self.load_env(path)
    return unless File.exist?(path)

    File.foreach(path) do |line|
      next if line.strip.empty? || line.start_with?("#")

      key, value = line.strip.delete_prefix("export ").split("=", 2)
      value = value.to_s
      value = value[1..-2] if value.length >= 2 && value[0] == value[-1] && %w[" '].include?(value[0])
      ENV[key] ||= value if key
    end
  end

  def self.env!(key)
    ENV.fetch(key) { raise KeyError, "Missing #{key} in the environment or .env" }
  end

  def self.scoring_periods(box)
    box.fetch("schedule").flat_map { |m| %w[home away].flat_map { |side| (m.dig(side, "pointsByScoringPeriod") || {}).keys } }.map(&:to_i).uniq.sort
  end

  def self.latest_final_week(league)
    league.fetch("schedule").select { |m| m["away"] && m["home"] }.group_by { |m| m["matchupPeriodId"] }
          .select { |_, games| games.none? { |m| m["winner"] == "UNDECIDED" } }.keys.max
  end

  # The week before ESPN's current one, when it's over but not yet final.
  def self.unfinalised_week(league)
    return nil if league.dig("status", "isActive") == false

    week = league.dig("status", "currentMatchupPeriod").to_i - 1
    week if week > (latest_final_week(league) || 0)
  end

  def self.utf8(text)
    text.to_s.dup.force_encoding(Encoding::UTF_8).scrub
  end

  def self.ended_yesterday?(league, box)
    latest = league.dig("status", "latestScoringPeriod")
    last = scoring_periods(box).max
    !latest.nil? && !last.nil? && latest - last == 1
  end

  # The league's recent posts to learn its voice from: weekly wrapups first, newest first.
  def self.example_posts(posts, count: 3)
    wrapups, others = posts.sort_by { |post| post["published_at"].to_s }.reverse.partition { |post| post["title"].to_s.match?(/\bweek \d+ wrapup\b/i) }
    (wrapups + others).first(count).map { |post| [post["title"].to_s, post["content"].to_s] }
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
