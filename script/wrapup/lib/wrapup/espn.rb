require "fileutils"
require "json"
require "net/http"

module Wrapup
  class Espn
    class Error < StandardError; end
    class AuthError < Error; end

    HOST = "https://lm-api-reads.fantasy.espn.com"

    def initialize(league_id:, season:, espn_s2:, swid:)
      @base = "#{HOST}/apis/v3/games/fba/seasons/#{season}/segments/0/leagues/#{league_id}"
      @cookie = "espn_s2=#{espn_s2}; SWID=#{swid}"
    end

    def league
      get(views: %w[mTeam mMatchupScore mSettings mStandings])
    end

    def boxscores(period)
      get(views: %w[mMatchupScore mBoxscore], params: { scoringPeriodId: 0 }, filter: { schedule: { filterMatchupPeriodIds: { value: [period] } } })
    end

    def rosters(scoring_period)
      get(views: %w[mRoster], params: { scoringPeriodId: scoring_period })
    end

    def transactions(scoring_period)
      get(views: %w[mTransactions2], params: { scoringPeriodId: scoring_period })
    end

    def save(dir, period:, fetched_on:)
      FileUtils.mkdir_p(dir)
      league = self.league
      box = boxscores(period)
      write(dir, "league", league)
      write(dir, "box", box)
      Wrapup.scoring_periods(box).each do |sp|
        write(dir, "roster#{sp}", rosters(sp))
        write(dir, "tx#{sp}", transactions(sp))
      end
      write(dir, "meta", { "period" => period, "fetched_on" => fetched_on.to_s, "latest_scoring_period" => league.dig("status", "latestScoringPeriod") })
    end

    private

    def write(dir, name, data)
      File.write(File.join(dir, "#{name}.json"), JSON.generate(data))
    end

    def get(views:, params: {}, filter: nil)
      query = URI.encode_www_form(views.map { |view| ["view", view] } + params.to_a)
      uri = URI("#{@base}?#{query}")
      request = Net::HTTP::Get.new(uri)
      request["Cookie"] = @cookie
      request["User-Agent"] = "Mozilla/5.0"
      request["x-fantasy-filter"] = JSON.generate(filter) if filter
      response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 15, read_timeout: 60) { |http| http.request(request) }
      raise AuthError, "ESPN returned #{response.code}: the ESPN_S2 and ESPN_SWID cookies have probably expired" if %w[401 403].include?(response.code)
      raise Error, "ESPN returned #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body)
    rescue SocketError, Timeout::Error, SystemCallError, OpenSSL::SSL::SSLError => e
      raise Error, "Couldn't reach ESPN: #{e.class}: #{e.message}"
    end
  end
end
