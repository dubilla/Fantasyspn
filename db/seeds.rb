abort "Seeds are sample data for development only." unless Rails.env.development?

Administrator.find_or_create_by!(email: "commish@example.com") do |admin|
  admin.first_name = "Commish"
  admin.last_name = "Ioner"
  admin.password = "password"
  admin.password_confirmation = "password"
end

[
  ["owner1@example.com", "Alex Alvarez", "Team Alpha"],
  ["owner2@example.com", "Blake Brooks", "Team Bravo"],
  ["owner3@example.com", "Casey Cho", "Team Charlie"]
].each do |email, name, team_name|
  Owner.find_or_initialize_by(email: email).update!(name: name, team_name: team_name)
end

(League.first || League.new).update!(name: "NBANHBL", wrapup_guide: <<~GUIDE)
  Voice: a commissioner writing for friends, wry and specific.

  1. An italic caption line about one team or GM.
  2. Three featured games, one paragraph each. Name two to four days per game, usually Sunday plus the big swings.
  3. "Around the rest of the league": one sentence per other game.
GUIDE

last_season = Season.find_or_create_by!(start_year: 2024) { |season| season.name = "2024–25" }
this_season = Season.find_or_create_by!(start_year: 2025) { |season| season.name = "2025–26" }

[
  {
    title: "Champion Crowned",
    season: last_season,
    published_at: 8.months.ago,
    sent_at: 8.months.ago,
    content: "**Team Charlie** takes the title in a seven-game final."
  },
  {
    title: "Draft Grades",
    season: last_season,
    published_at: 14.months.ago,
    sent_at: 14.months.ago,
    content: "Every team graded, from A+ to *see me after class*."
  },
  {
    title: "Week 1 Power Rankings",
    season: this_season,
    published_at: 3.days.ago,
    sent_at: 3.days.ago,
    content: "## The contenders\n\n1. **Team Alpha** looked unstoppable.\n2. **Team Bravo** rode a monster Sunday.\n\n## The pretenders\n\nEveryone else. Better luck next week."
  },
  {
    title: "Trade Deadline Recap",
    season: this_season,
    published_at: 1.day.ago,
    content: "Three trades went through before the deadline. Here's who won each one."
  },
  {
    title: "Playoff Preview (scheduled)",
    season: this_season,
    published_at: 3.days.from_now,
    content: "This post is scheduled and shouldn't be visible yet."
  },
  {
    title: "Half-written draft",
    season: this_season,
    published_at: nil,
    content: "Draft with no publish date."
  }
].each do |attrs|
  Post.find_or_initialize_by(title: attrs[:title]).update!(attrs)
end
