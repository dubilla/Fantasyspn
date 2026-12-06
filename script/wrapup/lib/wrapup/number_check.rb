require "set"

module Wrapup
  class NumberCheck
    NUMBER = /(?<![\w.$])\d{1,3}(?:,\d{3})+(?:\.\d+)?(?![\w])|(?<![\w.$])\d+(?:\.\d+)?(?!\.?\d)(?!(?!st|nd|rd|th)[a-z])/i

    def self.nicknames(guide) = guide.scan(/\b[A-Z][\w.]* "[^"\n]+" [A-Z]/).join(" ")

    def initialize(facts, fixed_text: "")
      @allowed = Set.new
      fixed_text.scan(/\d{1,3}(?:,\d{3})+|\d+/).each { |n| @allowed << n.delete(",") }
      @names = []
      collect(facts)
      teams = facts.fetch("standings", []).size
      (0..[teams, 12].max).each { |n| @allowed << n.to_s }
      week = facts["week"].to_i
      (1..week + 1).each { |n| @allowed << n.to_s }
      @names.sort_by! { |name| -name.length }
    end

    def unverified(text)
      scrubbed = @names.reduce(text) { |t, name| t.gsub(name, " ") }
      scrubbed.scan(NUMBER).map { |n| n.delete(",") }.map { |n| n.include?(".") ? n.sub(/0+\z/, "").delete_suffix(".") : n }.reject { |n| @allowed.include?(n) }.uniq
    end

    private

    def collect(value, key = nil)
      case value
      when Hash then value.each { |k, v| collect(v, k) }
      when Array then value.each { |v| collect(v, key) }
      when Numeric then allow(value)
      when String
        @names << value if %w[team player gm league].include?(key) && value.match?(/\d/)
        value.scan(/\d+(?:\.\d+)?/).each { |n| allow(n.to_f) } if %w[record all_play_record date].include?(key)
      end
    end

    def allow(number)
      @allowed << Wrapup.number(number.to_f.abs).to_s
    end
  end
end
