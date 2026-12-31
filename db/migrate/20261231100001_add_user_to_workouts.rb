class AddUserToWorkouts < ActiveRecord::Migration[8.1]
  # Workouts from before there were several users belong to the first one
  def up
    if select_value("SELECT COUNT(*) FROM workouts").positive? && select_value("SELECT COUNT(*) FROM users").zero?
      raise "There are workouts but no user they could belong to. Create one with bin/rails users:create and migrate again."
    end

    add_reference :workouts, :user, foreign_key: true, index: false
    execute "UPDATE workouts SET user_id = (SELECT MIN(id) FROM users)"
    change_column_null :workouts, :user_id, false

    remove_index :workouts, name: "index_workouts_on_status_and_started_at"
    remove_index :workouts, name: "index_workouts_on_in_progress"
    add_index :workouts, %i[user_id status started_at]
    # Only planned workouts can be in progress, so this allows one per user
    add_index :workouts, :user_id, unique: true, where: "started_at IS NOT NULL AND ended_at IS NULL", name: "index_workouts_on_in_progress"
  end

  def down
    remove_index :workouts, name: "index_workouts_on_in_progress"
    remove_index :workouts, %i[user_id status started_at]
    add_index :workouts, :status, unique: true, where: "started_at IS NOT NULL AND ended_at IS NULL", name: "index_workouts_on_in_progress"
    add_index :workouts, %i[status started_at]
    remove_reference :workouts, :user, foreign_key: true, index: false
  end
end
