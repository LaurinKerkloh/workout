load Rails.root.join("db/library.rb")

# Oaken is only bundled in development and test
Oaken.seed :library, :users, :workouts if defined?(Oaken)
