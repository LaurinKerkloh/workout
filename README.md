# Workout

App to plan and log workouts on the phone. Users have their own workouts and share the exercises. See `CLAUDE.md` for the stack, commands and conventions.

```sh
bin/setup --skip-server
bindev            # or bin/dev
```

Development sign-ins: `laurin@example.com` and `robin@example.com`, both with `password`.

## AI clients and API

An MCP server at `/mcp` and a small JSON API take bearer tokens. A token belongs to a user, and whatever uses it acts as that user. Create and revoke yours in the app under Settings → API tokens. A token is shown once: only a digest is stored.

`bin/rails db:seed:replant` gives the development user the token `development-only-token-for-mcp-and-api`. It replaces all data in the development database.

Connect Claude Code. The token ends up in Claude Code's config, and reading it from a variable keeps it out of the shell history:

```sh
read -rs WORKOUT_TOKEN
claude mcp add --transport http workout https://workout.example.com/mcp --header "Authorization: Bearer $WORKOUT_TOKEN"
```

Tools: `list_exercises`, `create_exercise`, `workout_history`, `get_workout`, `create_workout` and `update_workout`. AI clients only create and change drafts of workouts, which you approve in the app. A new exercise is in the shared library at once; they can't change or delete exercises.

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

## Users

There is no sign-up. Create users on the server; both commands ask for the email address and the password, so the password never gets into the shell history or the process list:

```sh
bin/rails users:create      # a new user
bin/rails users:password    # a new password, signs the user out everywhere
```

They need a terminal: use `ssh -t` or `docker exec -it`. A new password doesn't revoke the user's API tokens.

Every user has their own workouts, history and API tokens. The exercises are shared: everybody can add and change them, notes included, and delete the ones nobody uses.

## Running in production

The `Dockerfile` builds an image for a single server behind an SSL-terminating proxy. The databases live in `/rails/storage`, so keep that on a volume.

```sh
docker build -t workout .
docker run -d --name workout -p 127.0.0.1:8080:80 -v workout_storage:/rails/storage \
  -e RAILS_MASTER_KEY=<config/master.key> -e APP_HOST=workout.example.com workout
```

`APP_HOST` is the public host name, used in links in emails. Password reset emails also need `config.action_mailer.smtp_settings` in `config/environments/production.rb`. Without it, use `bin/rails users:password`.

## Deployment

`bin/setup-server` prepares a Debian 13 container once, `bin/deploy` puts the committed `main` on it. No Docker and no `master.key` on the server. [docs/deployment.md](docs/deployment.md) has the steps, rollback, backups and common failures.

[docs/roadmap.md](docs/roadmap.md) has what is planned next.
