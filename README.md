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
