# Fantasyspn

A newsletter for a fantasy sports league. The commissioner writes posts in the admin. Each post is published to the league's site and emailed to the league's owners.

## Stack

Ruby and Rails (versions in `.ruby-version` and `Gemfile`), Postgres, and ImageMagick for header images. Trestle runs the admin at `/admin`. Posts are written in markdown. There's no job server: due posts go out from an hourly task.

Production runs on Fly.io (app `fantasyspn`) with Neon Postgres, Cloudflare R2 for images and Resend for email.

## Running it locally

You need Postgres and ImageMagick running.

```sh
bundle install
bin/rails db:setup   # creates the dev and test databases and seeds sample data
bin/dev              # serves on port 3000 and logs to logs/dev.log
```

- Admin: `/admin`, signed in as `commish@example.com` / `password`
- Sent emails: `/letter_opener`
- Another port: `PORT=3009 bin/dev`, or put `PORT=3009` in a `.env` file
- Send posts that are due: `bin/rails send_posts`

## Tests

```sh
bin/rails test
```

CI runs the tests, brakeman and bundler-audit on every push.

## Deploying

Merging to `master` deploys once CI passes. To deploy by hand, run `bin/deploy`. It runs `fly deploy`, then points the hourly `send_posts` machine at the new image, or creates it.

Production secrets, set with `fly secrets set`: `SECRET_KEY_BASE`, `DATABASE_URL`, `RESEND_API_KEY`, `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `R2_BUCKET` and `DRAFTS_API_TOKEN`.

To add an admin in production:

```sh
fly console
bin/rails admin:create EMAIL=… PASSWORD=…
```

## Weekly wrapup

`script/wrapup/draft` drafts last week's wrapup from ESPN's data, following the wrapup guide kept in the admin, and saves it as a draft post for the commissioner to edit. If a finished week can't be drafted, the commissioner gets an email saying why. Its usage and the settings it reads are at the top of the file. On the mini, pm2 runs it on Mondays at 7am:

```sh
pm2 start script/wrapup/ecosystem.config.js && pm2 save
```

`script/wrapup/guide` prints the wrapup guide, or replaces it with a file.

## Drafts API

Requests send `Authorization: Bearer $DRAFTS_API_TOKEN`.

- `GET /api/league` and `PATCH /api/league`: read and replace the wrapup guide
- `GET /api/posts`: the league's recent published posts, newest first (`?limit=`, default 10, up to 50); the drafting script learns the league's voice from them
- `POST /api/posts`: save a draft post and email the commissioner a link to it
- `POST /api/drafting_failures`: email the commissioner why this week's wrapup couldn't be drafted
