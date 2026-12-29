# Workout

Single-user PWA to plan and log workouts. One `Workout` model covers both: a draft or plan becomes the log.

## Stack

- Ruby 4.0, Rails 8.1, SQLite, Solid Queue/Cache/Cable
- Views: ViewComponent, compiled by Herb through ReActionView (`intercept_erb`). Engine only: reactive templates (`config.slots`, `herb:state`, `data-herb-*`) are off.
- Hotwire (Turbo + Stimulus), importmap, plain CSS
- RSpec, Capybara + Selenium (headless Chrome), Oaken for dev/test seeds, Lookbook at `/lookbook`
- Standard through RuboCop, `herb-lint` for templates

## Commands

- `bindev` – run this checkout's server at `<worktree>.workout.localhost` (devtools, config in `.devtools/devtools.yml`)
- `wt new <branch>` – new worktree next to `main/`, with its own databases copied from main
- `bundle exec rspec [path:line]`, `bin/rubocop [-a]`, `bin/herb-lint app [--fix]`
- `bin/ci` – everything, steps in `config/ci.rb`

## Conventions

- Controllers stay minimal: read params, call one model method, render or redirect. Domain logic lives in the models.
- Components are presentational: plain values and slots in, no queries. Sidecar `.html.erb` templates, one preview each in `spec/components/previews`.
- CSS comes from the design system: `app/assets/stylesheets/design_system` (`tokens.css`, `components.css`, `wk-` classes) is a copy, so don't edit it. Additions go in other files in `app/assets/stylesheets` and use only tokens for colours, spacing and radii.
- One `accent` area and one primary button per screen; `rest` colours only for rest. Sentence case, no emoji, `×` not `x`, times as `1:30`.
- Comments only for the non-obvious why.
- English everywhere.
