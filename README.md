# Workout

Single-user app to plan and log workouts on the phone. See `CLAUDE.md` for the stack, commands and conventions.

```sh
bin/setup --skip-server
bindev            # or bin/dev
```

Development sign-in: `laurin@example.com` / `password`.

## AI clients and API

An MCP server at `/mcp` and a small JSON API share one static bearer token of at least 32 characters. Without one, both answer 401 to everything. Set it as `MCP_TOKEN` in the server's environment, which wins, or as `mcp_token` in the credentials:

```sh
bin/rails secret                 # makes a token
bin/rails credentials:edit       # mcp_token: …
```

`bindev` sets a token for local use (`.devtools/devtools.yml`); with `bin/dev`, pass `MCP_TOKEN` yourself.

Connect Claude Code. The token ends up in Claude Code's config, and reading it from a variable keeps it out of the shell history:

```sh
read -rs WORKOUT_TOKEN
claude mcp add --transport http workout https://workout.example.com/mcp --header "Authorization: Bearer $WORKOUT_TOKEN"
```

Tools: `list_exercises`, `workout_history`, `get_workout`, `create_workout` and `update_workout`. AI clients only create and change drafts, which you approve in the app.

The API takes and returns the JSON format of `WorkoutBuilder`:

| Request | |
| --- | --- |
| `GET /api/workouts` | summaries; filters `status`, `exercise_id`, `from` and `to` (days it was done), `limit` (10, at most 50) |
| `GET /api/workouts/:id` | one workout with all items |
| `POST /api/workouts` | creates a draft |
| `PATCH /api/workouts/:id` | changes a draft; `items` replace the whole tree |

Errors are `{"error": "items[0].exercise_id: unknown exercise 99"}` with 400 (filters, malformed JSON), 401, 404, 409 (not a draft), 413, 422 (invalid workout) or 429 (too many wrong tokens).

```sh
curl -H "Authorization: Bearer $WORKOUT_TOKEN" https://workout.example.com/api/workouts?status=completed
```

## Production data

`db/seeds.rb` only adds the exercise library (`db/library.rb`) in production: muscle groups, exercise groups and exercises. It runs with `bin/rails db:prepare` on a new database. Running it again is safe: it adds what's missing and leaves existing records alone.

```sh
bin/rails db:seed
```

It creates no user. Add yours in `bin/rails console`, where the password stays out of the shell history:

```ruby
User.create!(email_address: "you@example.com", password: IO.console.getpass("Password: "))
```

## Running in production

The `Dockerfile` builds an image for a single server behind an SSL-terminating proxy. The databases live in `/rails/storage`, so keep that on a volume.

```sh
docker build -t workout .
docker run -d --name workout -p 127.0.0.1:8080:80 -v workout_storage:/rails/storage \
  -e RAILS_MASTER_KEY=<config/master.key> -e APP_HOST=workout.example.com workout
```

`APP_HOST` is the public host name, used in links in emails. Password reset emails also need `config.action_mailer.smtp_settings` in `config/environments/production.rb`. Without it, change the password in `bin/rails console`.

## Deployment

`bin/setup-server` prepares a Debian 13 container once, `bin/deploy` puts the committed `main` on it. No Docker and no `master.key` on the server. [docs/deployment.md](docs/deployment.md) has the steps, rollback, backups and common failures.
