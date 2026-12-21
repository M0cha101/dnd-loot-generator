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

ActiveRecord::Schema[7.2].define(version: 2026_12_21_130000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "base_items", force: :cascade do |t|
    t.string "name"
    t.string "category"
    t.string "srd_index"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "generatable", default: true, null: false
    t.string "subcategory"
  end

  create_table "folders", force: :cascade do |t|
    t.string "name", null: false
    t.integer "position"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id", "name"], name: "index_folders_on_user_id_and_name", unique: true
    t.index ["user_id"], name: "index_folders_on_user_id"
  end

  create_table "histories", force: :cascade do |t|
    t.string "text", null: false
    t.datetime "last_used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "theme_id"
    t.index ["theme_id"], name: "index_histories_on_theme_id"
  end

  create_table "items", force: :cascade do |t|
    t.bigint "folder_id", null: false
    t.string "name"
    t.text "description"
    t.string "item_type"
    t.string "source"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["folder_id"], name: "index_items_on_folder_id"
  end

  create_table "quirks", force: :cascade do |t|
    t.string "text", null: false
    t.datetime "last_used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "theme_id"
    t.index ["theme_id"], name: "index_quirks_on_theme_id"
  end

  create_table "themes", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "last_used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_themes_on_name", unique: true
  end

  create_table "title_parts", force: :cascade do |t|
    t.bigint "theme_id", null: false
    t.string "kind", null: false
    t.string "text", null: false
    t.datetime "last_used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["theme_id", "kind", "text"], name: "index_title_parts_on_theme_id_and_kind_and_text", unique: true
    t.index ["theme_id"], name: "index_title_parts_on_theme_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "folders", "users"
  add_foreign_key "histories", "themes"
  add_foreign_key "items", "folders"
  add_foreign_key "quirks", "themes"
  add_foreign_key "title_parts", "themes"
end
