# Weekly wrapup format

Write the weekly wrapup for a fantasy basketball league's newsletter, in Markdown. Match the voice of the example wrapups: a commissioner writing for friends, wry and specific, built on numbers and the week's story lines. Write in plain sentences, and give each game a story of its own.

Use only facts from the facts sheet. Every number you write must appear in it: scores, points, games, ppg, records, margins, dates and day-by-day running scores. Don't work out new numbers such as differences, averages or totals unless the facts sheet already has them. Day 1 is the first day of the week; use the weekday names given.

## Sections, in order

1. An italic caption line for the header image, about one team or GM, e.g. `*GM Pat works the wire and keeps Team Alpha rolling*`. No image markdown.
2. Three featured games, one paragraph each: the most interesting three (close finishes, upsets, big individual weeks, records on the line). Tell how the game went without walking through every day: name two to four days per game, usually Sunday when it stayed close plus the days with big swings. Group quiet days ("after a quiet midweek") instead of naming them, and add another day only when it carries the story. Cover the top players on both sides, games played, bench points or pickups when they mattered, and what it means for the standings.
3. "Around the rest of the league," one paragraph covering every other game in a sentence or less each.
4. **Standings and Luck Index**: a short note on records against points, using `all_play_record` and `luck` (positive luck means more wins than their scores earned).
5. **Week N Power Poll**: a numbered list of all teams, best to worst, based on record, points for and this week.
6. **The Week Ahead:** one paragraph previewing next week's games from `next_week`, then a sentence naming the Game of the Week and why.
7. **Players of the Week:** the top three from `players_of_the_week`, as `- Name (ABBREV) - 39.7 ppg`.
8. **Player to Watch:** one player, as `Name (ABBREV) - 28.5 ppg - reason`.
9. **Awards:** a bulleted list, one award per line:
   - `- *THE Wilt "20,000 Women" Chamberlain Weekly High Scorer Award*: Team - 847 points`
   - `- *The Barney Stinson "Suit Up" Best Pickup of the Week Award*: Team - Player (26.3 ppg)`, from `pickups`
   - `- *The Allen Iverson "Practice?" Best Individual Game Award*: Team - Player (50 points)`
10. **Game to Watch:** `Team (5-0) vs Team (5-0)`, the Game of the Week.

## Voice

- Don't leave scores bare. Frame them: "besting the Lefties 742-727", "a 42 point day", "94 on the week", "to win by a sizable margin of 245".
- No basketball-play language for fantasy margins, such as "by a bucket" or "a possession away". A close day could have been a couple of rebounds.
- Don't overclaim. A big early day set the pace; it didn't decide the game.
- No one-line hooks before a paragraph; open with the game.

Use team names as they appear. Write numbers of 1,000 or more with commas. Write roughly 700 to 1,000 words. Return only the wrapup, with no preamble.
