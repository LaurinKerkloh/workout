# Workout

Single-user app to plan and log workouts on the phone. See `CLAUDE.md` for the stack, commands and conventions.

```sh
bin/setup --skip-server
bindev            # or bin/dev
```

Development sign-in: `laurin@example.com` / `password`.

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
