class CreateWorkouts < ActiveRecord::Migration[8.1]
  def change
    create_table :workouts do |t|
      t.string :name, null: false
      t.text :notes
      t.string :status, null: false, default: "draft"
      t.date :scheduled_on
      t.datetime :started_at
      t.datetime :ended_at

      t.timestamps

      # Only planned workouts can be in progress, so this allows one in total
      t.index :status, unique: true, where: "started_at IS NOT NULL AND ended_at IS NULL", name: "index_workouts_on_in_progress"
      t.index %i[status started_at]
      t.check_constraint "(status = 'completed') = (ended_at IS NOT NULL)", name: "workouts_completed_has_ended"
      t.check_constraint "ended_at IS NULL OR started_at IS NOT NULL", name: "workouts_ended_has_started"
      t.check_constraint "status != 'draft' OR started_at IS NULL", name: "workouts_draft_not_started"
    end

    create_table :items do |t|
      t.references :workout, null: false, foreign_key: true, index: false
      t.references :parent_item, foreign_key: {to_table: :items}
      t.integer :position, null: false
      t.integer :rest_after_seconds, null: false, default: 0
      t.references :itemable, polymorphic: true, null: false, index: {unique: true}

      t.timestamps

      t.index %i[workout_id parent_item_id position]
    end

    create_table :sections do |t|
      t.string :name, null: false

      t.timestamps
    end

    create_table :supersets do |t|
      t.integer :rest_between_rounds, null: false, default: 0

      t.timestamps
    end

    create_table :performances do |t|
      t.references :exercise, null: false, foreign_key: true
      t.integer :rest_between_sets, null: false, default: 0
      t.text :notes
      t.text :next_time_notes

      t.timestamps
    end

    create_table :exercise_sets do |t|
      t.references :performance, null: false, foreign_key: true, index: false
      t.integer :number, null: false
      t.string :side, null: false, default: "both"
      t.string :status, null: false, default: "planned"
      t.integer :reps
      t.integer :seconds
      t.decimal :weight, precision: 6, scale: 2
      t.datetime :completed_at

      t.timestamps

      t.index %i[performance_id number side], unique: true
      t.check_constraint "(status = 'done') = (completed_at IS NOT NULL)", name: "exercise_sets_done_has_completed"
    end
  end
end
