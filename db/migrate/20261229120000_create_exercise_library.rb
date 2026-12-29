class CreateExerciseLibrary < ActiveRecord::Migration[8.1]
  def change
    create_table :muscle_groups do |t|
      t.string :name, null: false, index: {unique: true}

      t.timestamps
    end

    create_table :exercise_groups do |t|
      t.string :name, null: false, index: {unique: true}

      t.timestamps
    end

    create_table :exercises do |t|
      t.references :exercise_group, foreign_key: true
      t.string :name, null: false, index: {unique: true}
      t.text :about
      t.string :focus
      t.text :notes
      t.string :laterality, null: false, default: "bilateral"
      t.string :measure, null: false, default: "reps"
      t.boolean :weighted, null: false, default: true

      t.timestamps
    end

    create_table :exercise_muscles do |t|
      t.references :exercise, null: false, foreign_key: true, index: false
      t.references :muscle_group, null: false, foreign_key: true
      t.string :role, null: false, default: "primary"

      t.timestamps

      t.index %i[exercise_id muscle_group_id], unique: true
    end
  end
end
