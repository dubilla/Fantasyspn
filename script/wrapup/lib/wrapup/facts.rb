module Wrapup
  class Facts
    class Error < StandardError; end

    INACTIVE_SLOTS = [12, 13].freeze
    WEEKDAYS = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday].freeze

    def self.from_dir(dir)
      read = ->(name) { JSON.parse(File.read(File.join(dir, "#{name}.json"))) }
      box = read.("box")
      sps = Wrapup.scoring_periods(box)
      new(league: read.("league"), box: box, meta: read.("meta"),
          rosters: sps.to_h { |sp| [sp, read.("roster#{sp}")] },
          transactions: sps.to_h { |sp| [sp, read.("tx#{sp}")] })
    end

    def initialize(league:, box:, rosters:, transactions:, meta:)
      @league, @box, @rosters, @transactions, @meta = league, box, rosters, transactions, meta
      @period = meta.fetch("period")
      @scoring_periods = rosters.keys.sort
      tally
    end

    def to_h
      {
        "league" => @league.dig("settings", "name"),
        "week" => @period,
        "days" => days,
        "standings" => standings,
        "matchups" => matchups,
        "players_of_the_week" => players_of_the_week,
        "best_single_games" => best_single_games,
        "bench_points" => bench_points,
        "pickups" => pickups,
        "high_scorer" => high_scorer,
        "average_games_played" => Wrapup.number(@games.values.sum.to_f / teams.size),
        "next_week" => next_week
      }
    end

    private

    def teams
      @teams ||= @league.fetch("teams").to_h { |t| [t["id"], t] }
    end

    def members
      @members ||= @league.fetch("members", []).to_h { |m| [m["id"], m] }
    end

    def team_name(id)
      t = teams.fetch(id)
      t["name"].to_s.strip.empty? ? "#{t['location']} #{t['nickname']}".strip : t["name"].strip
    end

    def gm(id)
      member = members[teams.fetch(id)["primaryOwner"]]
      member && [member["firstName"], member["lastName"]].compact.join(" ")
    end

    def abbrev(id) = teams.fetch(id)["abbrev"]

    def record(id)
      overall = teams.fetch(id).dig("record", "overall") || {}
      "#{overall['wins'].to_i}-#{overall['losses'].to_i}#{"-#{overall['ties']}" if overall['ties'].to_i.positive?}"
    end

    def day_number(sp) = @scoring_periods.index(sp) + 1

    def date(sp)
      Date.parse(@meta.fetch("fetched_on")) - (@meta.fetch("latest_scoring_period") - sp)
    end

    def weekday(sp) = WEEKDAYS[date(sp).wday]

    def tally
      @players = Hash.new { |h, k| h[k] = { points: 0.0, games: 0, best: 0.0 } }
      @daily = Hash.new { |h, k| h[k] = Hash.new(0.0) }
      @games = Hash.new(0)
      @bench = Hash.new(0.0)
      @single_games = []
      @names = {}

      active = Hash.new { |h, k| h[k] = [] }
      @rosters.each do |sp, data|
        data.fetch("teams").each do |team|
          team.dig("roster", "entries").to_a.each do |entry|
            player = entry.dig("playerPoolEntry", "player")
            @names[player["id"]] = player["fullName"]
            stat = player.fetch("stats", []).find { |s| s["scoringPeriodId"] == sp && s["statSplitTypeId"] == 5 && s["statSourceId"].zero? }
            next if stat.nil? || stat["stats"].to_h.empty?

            points = stat["appliedTotal"].to_f
            if INACTIVE_SLOTS.include?(entry["lineupSlotId"])
              @bench[team["id"]] += points
            else
              active[[team["id"], sp]] << [player, points]
            end
          end
        end
      end

      espn_daily = daily_points
      active.each do |(team_id, sp), rows|
        next if espn_daily.dig(team_id, sp)&.zero?

        rows.each { |player, points| tally_player(team_id, player, sp, points) }
      end

      verify_totals
    end

    def tally_player(team_id, player, sp, points)
      line = @players[[team_id, player["id"]]]
      line[:points] += points
      line[:games] += 1
      line[:best] = [line[:best], points].max
      @daily[team_id][sp] += points
      @games[team_id] += 1
      @single_games << { player: player["fullName"], team_id: team_id, points: points, sp: sp }
    end

    def daily_points
      @box.fetch("schedule").each_with_object({}) do |m, out|
        %w[home away].each do |side|
          next unless m[side]

          out[m.dig(side, "teamId")] = m.dig(side, "pointsByScoringPeriod").to_h.to_h { |sp, pts| [sp.to_i, pts.to_f] }
        end
      end
    end

    def verify_totals
      @box.fetch("schedule").each do |m|
        %w[home away].each do |side|
          next unless m[side]

          id = m.dig(side, "teamId")
          espn = m.dig(side, "totalPoints").to_f
          mine = @daily[id].values.sum
          raise Error, "#{team_name(id)}: ESPN has #{espn}, rosters add up to #{mine.round(1)}" if (espn - mine).abs > 0.5
        end
      end
    end

    def days
      @scoring_periods.map do |sp|
        { "day" => day_number(sp), "date" => date(sp).iso8601, "weekday" => weekday(sp),
          "games_played" => @single_games.count { |g| g[:sp] == sp } }
      end
    end

    def standings
      rows = teams.keys.map do |id|
        overall = teams[id].dig("record", "overall") || {}
        { "team" => team_name(id), "abbrev" => abbrev(id), "gm" => gm(id), "record" => record(id),
          "points_for" => Wrapup.number(overall["pointsFor"]), "points_against" => Wrapup.number(overall["pointsAgainst"]),
          "seed" => teams[id]["playoffSeed"], "all_play_record" => all_play_record(id), "luck" => luck(id) }
      end
      rows.sort_by { |r| [r["seed"] || 99, -r["points_for"]] }
    end

    def full_games(schedule) = schedule.select { |m| m["away"] && m["home"] }

    def matchups
      full_games(@box.fetch("schedule")).map do |m|
        away, home = m["away"]["teamId"], m["home"]["teamId"]
        running = { away => 0.0, home => 0.0 }
        daily = @scoring_periods.map do |sp|
          running[away] += @daily[away][sp]
          running[home] += @daily[home][sp]
          { "day" => day_number(sp), "weekday" => weekday(sp),
            "away_points" => Wrapup.number(@daily[away][sp]), "home_points" => Wrapup.number(@daily[home][sp]),
            "away_running" => Wrapup.number(running[away]), "home_running" => Wrapup.number(running[home]) }
        end
        scores = { away => m["away"]["totalPoints"].to_f, home => m["home"]["totalPoints"].to_f }
        {
          "away" => side(away, scores[away]), "home" => side(home, scores[home]),
          "winner" => { "AWAY" => team_name(away), "HOME" => team_name(home) }.fetch(m["winner"], "tie"),
          "margin" => Wrapup.number((scores[away] - scores[home]).abs),
          "daily" => daily
        }
      end.sort_by { |m| m["margin"] }
    end

    def side(id, score)
      top = @players.select { |(team, _), _| team == id }.map { |(_, pid), line| player_line(pid, line) }.sort_by { |p| -p["points"] }.first(4)
      { "team" => team_name(id), "abbrev" => abbrev(id), "gm" => gm(id), "record" => record(id), "score" => Wrapup.number(score),
        "games_played" => @games[id], "bench_points" => Wrapup.number(@bench[id]),
        "pickups" => adds.count { |a| a[:team_id] == id }, "top_players" => top }
    end

    def player_line(pid, line)
      { "player" => @names[pid], "points" => Wrapup.number(line[:points]), "games" => line[:games],
        "ppg" => Wrapup.number(line[:points] / line[:games]), "best_game" => Wrapup.number(line[:best]) }
    end

    def players_of_the_week
      @players.select { |_, line| line[:games] >= 3 }
              .map { |(team, pid), line| player_line(pid, line).merge("team" => team_name(team), "abbrev" => abbrev(team)) }
              .sort_by { |p| -p["ppg"] }.first(6)
    end

    def best_single_games
      @single_games.sort_by { |g| -g[:points] }.first(5).map do |g|
        { "player" => g[:player], "team" => team_name(g[:team_id]), "abbrev" => abbrev(g[:team_id]),
          "points" => Wrapup.number(g[:points]), "day" => day_number(g[:sp]), "weekday" => weekday(g[:sp]) }
      end
    end

    def bench_points
      @bench.select { |_, points| points.positive? }.sort_by { |_, points| -points }
            .map { |id, points| { "team" => team_name(id), "points" => Wrapup.number(points) } }
    end

    def adds
      @adds ||= @transactions.flat_map do |sp, data|
        data.fetch("transactions", []).select { |tx| tx["status"] == "EXECUTED" }.flat_map do |tx|
          tx.fetch("items", []).select { |item| item["type"] == "ADD" }.map { |item| { team_id: item["toTeamId"], player_id: item["playerId"], sp: sp, key: [tx["id"], item["playerId"]] } }
        end
      end.uniq { |a| a[:key] }
    end

    def pickups
      adds.select { |a| @names[a[:player_id]] }.map do |a|
        line = @players.fetch([a[:team_id], a[:player_id]], { points: 0.0, games: 0 })
        { "team" => team_name(a[:team_id]), "player" => @names[a[:player_id]],
          "day" => day_number(a[:sp]), "weekday" => weekday(a[:sp]),
          "points_this_week" => Wrapup.number(line[:points]), "games_this_week" => line[:games],
          "ppg_this_week" => line[:games].zero? ? 0 : Wrapup.number(line[:points] / line[:games]) }
      end.sort_by { |p| -p["points_this_week"] }
    end

    def high_scorer
      m = @box.fetch("schedule").flat_map { |x| [x["away"], x["home"]] }.compact.max_by { |s| s["totalPoints"].to_f }
      { "team" => team_name(m["teamId"]), "points" => Wrapup.number(m["totalPoints"]) }
    end

    def decided_periods
      @decided_periods ||= full_games(@league.fetch("schedule")).select { |m| m["matchupPeriodId"] <= @period && m["winner"] != "UNDECIDED" && m["playoffTierType"].to_s.then { |t| t.empty? || t == "NONE" } }.group_by { |m| m["matchupPeriodId"] }
    end

    def all_play(id)
      @all_play ||= Hash.new do |h, team|
        wins = losses = 0
        decided_periods.each_value do |ms|
          scores = ms.flat_map { |m| [m["away"], m["home"]] }.to_h { |s| [s["teamId"], s["totalPoints"].to_f] }
          mine = scores[team] or next
          scores.except(team).each_value { |other| mine > other ? wins += 1 : (losses += 1 if mine < other) }
        end
        h[team] = [wins, losses]
      end
      @all_play[id]
    end

    def all_play_record(id) = all_play(id).join("-")

    def luck(id)
      wins, losses = all_play(id)
      return 0 if (wins + losses).zero?

      overall = teams[id].dig("record", "overall") || {}
      games = overall["wins"].to_i + overall["losses"].to_i
      Wrapup.number(overall["wins"].to_i - (wins.to_f / (wins + losses) * games))
    end

    def next_week
      full_games(@league.fetch("schedule")).select { |m| m["matchupPeriodId"] == @period + 1 }.map do |m|
        %w[away home].to_h do |s|
          id = m[s]["teamId"]
          [s, { "team" => team_name(id), "record" => record(id), "points_for" => Wrapup.number(teams[id].dig("record", "overall", "pointsFor")) }]
        end
      end
    end
  end
end
