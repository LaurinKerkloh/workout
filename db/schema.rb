# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2027_01_02_100000) do
  create_table "api_tokens", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "name", null: false
    t.string "token_digest", null: false
    t.datetime "last_used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["token_digest"], name: "index_api_tokens_on_token_digest", unique: true
    t.index ["user_id", "name"], name: "index_api_tokens_on_user_id_and_name", unique: true
  end

  create_table "exercise_groups", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_exercise_groups_on_name", unique: true
  end

  create_table "exercise_muscles", force: :cascade do |t|
    t.integer "exercise_id", null: false
    t.integer "muscle_group_id", null: false
    t.string "role", default: "primary", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_id", "muscle_group_id"], name: "index_exercise_muscles_on_exercise_id_and_muscle_group_id", unique: true
    t.index ["muscle_group_id"], name: "index_exercise_muscles_on_muscle_group_id"
  end

  create_table "exercise_sets", force: :cascade do |t|
    t.integer "performance_id", null: false
    t.integer "number", null: false
    t.string "side", default: "both", null: false
    t.string "status", default: "planned", null: false
    t.integer "reps"
    t.integer "seconds"
    t.decimal "weight", precision: 6, scale: 2
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["performance_id", "number", "side"], name: "index_exercise_sets_on_performance_id_and_number_and_side", unique: true
    t.check_constraint "(status = 'done') = (completed_at IS NOT NULL)", name: "exercise_sets_done_has_completed"
  end

  create_table "exercises", force: :cascade do |t|
    t.integer "exercise_group_id"
    t.string "name", null: false
    t.text "about"
    t.string "focus"
    t.text "notes"
    t.string "laterality", default: "bilateral", null: false
    t.string "measure", default: "reps", null: false
    t.boolean "weighted", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "assistable", default: false, null: false
    t.index ["exercise_group_id"], name: "index_exercises_on_exercise_group_id"
    t.index ["name"], name: "index_exercises_on_name", unique: true
  end

  create_table "items", force: :cascade do |t|
    t.integer "workout_id", null: false
    t.integer "parent_item_id"
    t.integer "position", null: false
    t.integer "rest_after_seconds", default: 0, null: false
    t.string "itemable_type", null: false
    t.integer "itemable_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["itemable_type", "itemable_id"], name: "index_items_on_itemable", unique: true
    t.index ["parent_item_id"], name: "index_items_on_parent_item_id"
    t.index ["workout_id", "parent_item_id", "position"], name: "index_items_on_workout_id_and_parent_item_id_and_position"
  end

  create_table "muscle_groups", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_muscle_groups_on_name", unique: true
  end

  create_table "performances", force: :cascade do |t|
    t.integer "exercise_id", null: false
    t.integer "rest_between_sets", default: 0, null: false
    t.text "notes"
    t.text "next_time_notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_id"], name: "index_performances_on_exercise_id"
  end

  create_table "sections", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "supersets", force: :cascade do |t|
    t.integer "rest_between_rounds", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  create_table "workouts", force: :cascade do |t|
    t.string "name", null: false
    t.text "notes"
    t.string "status", default: "draft", null: false
    t.date "scheduled_on"
    t.datetime "started_at"
    t.datetime "ended_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["user_id", "status", "started_at"], name: "index_workouts_on_user_id_and_status_and_started_at"
    t.index ["user_id"], name: "index_workouts_on_in_progress", unique: true, where: "started_at IS NOT NULL AND ended_at IS NULL"
    t.check_constraint "(status = 'completed') = (ended_at IS NOT NULL)", name: "workouts_completed_has_ended"
    t.check_constraint "ended_at IS NULL OR started_at IS NOT NULL", name: "workouts_ended_has_started"
    t.check_constraint "status != 'draft' OR started_at IS NULL", name: "workouts_draft_not_started"
  end

  add_foreign_key "api_tokens", "users"
  add_foreign_key "exercise_muscles", "exercises"
  add_foreign_key "exercise_muscles", "muscle_groups"
  add_foreign_key "exercise_sets", "performances"
  add_foreign_key "exercises", "exercise_groups"
  add_foreign_key "items", "items", column: "parent_item_id"
  add_foreign_key "items", "workouts"
  add_foreign_key "performances", "exercises"
  add_foreign_key "sessions", "users"
  add_foreign_key "workouts", "users"
end
