module EspnData
  BENCH = 12
  IR = 13
  ACTIVE = 0

  TEAMS = [
    { "id" => 1, "abbrev" => "AAA", "name" => "Team Alpha", "primaryOwner" => "m1", "playoffSeed" => 1, "record" => { "overall" => { "wins" => 2, "losses" => 0, "pointsFor" => 300.0, "pointsAgainst" => 200.0 } } },
    { "id" => 2, "abbrev" => "BBB", "name" => "Team Bravo", "primaryOwner" => "m2", "playoffSeed" => 3, "record" => { "overall" => { "wins" => 1, "losses" => 1, "pointsFor" => 260.0, "pointsAgainst" => 250.0 } } },
    { "id" => 3, "abbrev" => "CCC", "name" => "Charlie 76ers", "primaryOwner" => "m3", "playoffSeed" => 2, "record" => { "overall" => { "wins" => 1, "losses" => 1, "pointsFor" => 240.0, "pointsAgainst" => 230.0 } } },
    { "id" => 4, "abbrev" => "DDD", "name" => "Team Delta", "primaryOwner" => "m4", "playoffSeed" => 4, "record" => { "overall" => { "wins" => 0, "losses" => 2, "pointsFor" => 180.0, "pointsAgainst" => 300.0 } } }
  ].freeze

  # [team, player id, name, slot, { scoring period => points }]
  LINES = [
    [1, 101, "Ada Guard", ACTIVE, { 10 => 40, 11 => 30 }],
    [1, 102, "Bo Center", BENCH, { 10 => 25 }],
    [1, 103, "Cy Wing", IR, { 11 => 12 }],
    [2, 201, "Di Forward", ACTIVE, { 10 => 20, 11 => 35 }],
    [2, 202, "Ed Pickup", ACTIVE, { 11 => 22 }],
    [3, 301, "Flo Big", ACTIVE, { 10 => 33, 11 => 31 }],
    [4, 401, "Gus Small", ACTIVE, { 10 => 10, 11 => 15 }],
    [4, 402, "Hal Idle", ACTIVE, { 10 => :dnp, 11 => :dnp }]
  ].freeze

  module_function

  def team_points(team)
    LINES.select { |l| l[0] == team && l[3] == ACTIVE }.sum { |l| l[4].values.grep(Numeric).sum }.to_f
  end

  def side(team)
    { "teamId" => team, "totalPoints" => team_points(team), "pointsByScoringPeriod" => { "10" => 1, "11" => 1 } }
  end

  def schedule_entry(period, away, home, winner, away_points: nil, home_points: nil)
    { "matchupPeriodId" => period, "winner" => winner,
      "away" => { "teamId" => away, "totalPoints" => away_points || team_points(away) },
      "home" => { "teamId" => home, "totalPoints" => home_points || team_points(home) } }
  end

  def league
    {
      "settings" => { "name" => "Test League" },
      "status" => { "currentMatchupPeriod" => 3, "latestScoringPeriod" => 12 },
      "members" => %w[m1 m2 m3 m4].each_with_index.map { |id, i| { "id" => id, "firstName" => "GM#{i + 1}", "lastName" => "Last" } },
      "teams" => TEAMS,
      "schedule" => [
        schedule_entry(1, 1, 2, "AWAY", away_points: 150.0, home_points: 100.0),
        schedule_entry(1, 3, 4, "HOME", away_points: 90.0, home_points: 95.0),
        schedule_entry(2, 1, 2, "HOME"),
        schedule_entry(2, 3, 4, "AWAY"),
        schedule_entry(3, 1, 3, "UNDECIDED", away_points: 0.0, home_points: 0.0),
        schedule_entry(3, 2, 4, "UNDECIDED", away_points: 0.0, home_points: 0.0),
        { "matchupPeriodId" => 3, "winner" => "UNDECIDED", "home" => { "teamId" => 4, "totalPoints" => 0.0 } }
      ]
    }
  end

  def box
    { "schedule" => [{ "matchupPeriodId" => 2, "winner" => "HOME", "away" => side(1), "home" => side(2) },
                     { "matchupPeriodId" => 2, "winner" => "AWAY", "away" => side(3), "home" => side(4) },
                     { "matchupPeriodId" => 2, "winner" => "UNDECIDED", "home" => side(4).merge("totalPoints" => 25.0) }] }
  end

  def rosters(sp)
    { "teams" => TEAMS.map do |team|
      entries = LINES.select { |l| l[0] == team["id"] }.reject { |l| l[1] == 202 && sp == 10 }.map do |_, id, name, slot, points|
        stats = points.select { |s, _| s == sp }.map do |s, p|
          played = p != :dnp
          { "scoringPeriodId" => s, "statSplitTypeId" => 5, "statSourceId" => 0, "appliedTotal" => played ? p.to_f : 0.0, "stats" => played ? { "0" => p.to_f } : {} }
        end
        stats << { "scoringPeriodId" => sp, "statSplitTypeId" => 1, "statSourceId" => 0, "appliedTotal" => 999.0 }
        { "playerId" => id, "lineupSlotId" => slot, "playerPoolEntry" => { "player" => { "id" => id, "fullName" => name, "stats" => stats } } }
      end
      { "id" => team["id"], "roster" => { "entries" => entries } }
    end }
  end

  def transactions(sp)
    return { "transactions" => [] } unless sp == 11

    { "transactions" => [
      { "id" => "tx1", "status" => "EXECUTED", "items" => [{ "type" => "ADD", "toTeamId" => 2, "playerId" => 202 }, { "type" => "DROP", "fromTeamId" => 2, "playerId" => 299 }] },
      { "id" => "tx2", "status" => "CANCELED", "items" => [{ "type" => "ADD", "toTeamId" => 4, "playerId" => 499 }] }
    ] }
  end

  def facts(**overrides)
    Wrapup::Facts.new(league: league, box: box, rosters: { 10 => rosters(10), 11 => rosters(11) },
                      transactions: { 10 => transactions(10), 11 => transactions(11) },
                      meta: { "period" => 2, "fetched_on" => "2026-11-24", "latest_scoring_period" => 12 }, **overrides)
  end
end
