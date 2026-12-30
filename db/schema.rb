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

ActiveRecord::Schema[8.1].define(version: 2026_12_30_190000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "challenges", id: :serial, force: :cascade do |t|
    t.date "date"
    t.integer "time_allowed"
    t.text "bonus_one"
    t.text "bonus_two"
    t.text "bonus_three"
    t.text "bonus_four"
    t.text "bonus_five"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "published", default: false, null: false
  end

  create_table "checkpoints", id: :serial, force: :cascade do |t|
    t.integer "number"
    t.string "grid_reference"
    t.text "description"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["number"], name: "index_checkpoints_on_number", unique: true
  end

  create_table "goals", id: :serial, force: :cascade do |t|
    t.integer "challenge_id"
    t.integer "checkpoint_id"
    t.integer "points_value"
    t.boolean "compulsory", default: false, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "start_point", default: false, null: false
    t.index ["challenge_id", "checkpoint_id"], name: "index_goals_on_challenge_id_and_checkpoint_id", unique: true
  end

  create_table "members", id: :serial, force: :cascade do |t|
    t.text "name"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "team_id"
    t.index ["team_id"], name: "index_members_on_team_id"
  end

  create_table "messages", id: :serial, force: :cascade do |t|
    t.integer "team_number"
    t.datetime "gps_fix_timestamp", precision: nil
    t.text "latitude"
    t.text "longitude"
    t.text "speed"
    t.string "battery_voltage"
    t.integer "rssi"
    t.text "mobile_number"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "battery_level"
  end

  create_table "teams", id: :serial, force: :cascade do |t|
    t.string "name"
    t.integer "score"
    t.string "planned_start_time"
    t.string "finish_time"
    t.string "phone_in_time"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "challenge_id"
    t.integer "group", default: 0
    t.string "actual_start_time"
    t.text "visited"
    t.boolean "disqualified", default: false, null: false
    t.boolean "dropped_out", default: false, null: false
    t.boolean "forgot_to_phone_in", default: false, null: false
    t.boolean "manually_disqualified", default: false, null: false
    t.index ["challenge_id", "planned_start_time"], name: "index_teams_on_challenge_id_and_planned_start_time", unique: true
  end

  create_table "users", id: :serial, force: :cascade do |t|
    t.string "name"
    t.text "email"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "password_digest"
    t.string "remember_digest"
    t.boolean "admin", default: false, null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "goals", "challenges"
  add_foreign_key "goals", "checkpoints"
  add_foreign_key "members", "teams"
  add_foreign_key "teams", "challenges"
end
