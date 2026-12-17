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

ActiveRecord::Schema[8.1].define(version: 2026_12_16_140000) do
  create_table "access_configs", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.text "organization"
    t.text "job_description"
    t.text "research_intentions"
    t.text "specification"
    t.text "tos_agreement"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["project_id"], name: "index_access_configs_on_project_id"
  end

  create_table "active_storage_attachments", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name", limit: 255, null: false
    t.string "record_type", limit: 255, null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true, length: { record_type: 191, name: 191 }
  end

  create_table "active_storage_blobs", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "key", limit: 255, null: false
    t.string "filename", limit: 255, null: false
    t.string "content_type", limit: 255
    t.text "metadata", size: :long
    t.bigint "byte_size", null: false
    t.string "checksum", limit: 255
    t.datetime "created_at", precision: nil, null: false
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true, length: 191
  end

  create_table "active_storage_variant_records", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "affiliate_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "affiliate_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name"
    t.string "first_name"
    t.string "last_name"
    t.index ["affiliate_id"], name: "index_affiliate_translations_on_affiliate_id"
    t.index ["locale"], name: "index_affiliate_translations_on_locale"
  end

  create_table "affiliates", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "type"
    t.string "name_type"
    t.integer "project_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "first_name"
    t.string "last_name"
    t.index ["project_id"], name: "index_affiliates_on_project_id"
  end

  create_table "annotation_translations", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "annotation_id"
    t.string "locale", limit: 255
    t.text "text", size: :long
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["annotation_id", "locale"], name: "index_annotation_translations_on_ass_id_and_locale", unique: true
    t.index ["annotation_id"], name: "index_annotation_translations_on_annotation_id"
  end

  create_table "annotations", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "interview_id"
    t.string "author", limit: 255
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.integer "user_content_id"
    t.integer "segment_id"
    t.integer "author_id"
    t.string "workflow_state", default: "public"
    t.index ["interview_id"], name: "index_annotations_on_interview_id"
    t.index ["segment_id"], name: "index_annotations_on_segment_id"
  end

  create_table "archiving_batches", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "number", null: false
    t.bigint "project_id", null: false
    t.timestamp "created_at"
    t.timestamp "updated_at"
    t.index ["project_id"], name: "index_archiving_batches_on_project_id"
  end

  create_table "archiving_batches_interviews", id: false, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "interview_id", null: false
    t.bigint "archiving_batch_id", null: false
    t.index ["archiving_batch_id"], name: "index_archiving_batches_interviews_on_archiving_batch_id"
  end

  create_table "banners", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.text "message_en", size: :medium
    t.text "message_de", size: :medium
    t.boolean "active", default: false, null: false
    t.datetime "start_date", default: -> { "CURRENT_TIMESTAMP(6)" }, null: false
    t.datetime "end_date", default: -> { "(now() + interval 10 day)" }, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "edit_mode_only", default: false, null: false
  end

  create_table "biographical_entries", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "person_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "workflow_state", limit: 255, default: "unshared"
  end

  create_table "biographical_entry_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "biographical_entry_id", null: false
    t.string "locale", limit: 255, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.text "text", size: :long
    t.string "start_date", limit: 255
    t.string "end_date", limit: 255
    t.index ["biographical_entry_id", "locale"], name: "index_biographical_entry_translations_on_ass_id_and_locale", unique: true
    t.index ["biographical_entry_id"], name: "index_biographical_entry_translations_on_biographical_entry_id"
    t.index ["locale"], name: "index_biographical_entry_translations_on_locale", length: 191
  end

  create_table "collection_translations", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "collection_id"
    t.string "locale", limit: 255
    t.string "countries", limit: 255
    t.string "responsibles", limit: 255
    t.text "interviewers", size: :long
    t.string "name", limit: 255
    t.text "notes", size: :long
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.string "homepage"
    t.index ["collection_id", "locale"], name: "index_collection_translations_on_ass_id_and_locale", unique: true
    t.index ["collection_id"], name: "index_collection_translations_on_collection_id"
  end

  create_table "collections", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.integer "project_id"
    t.integer "institution_id"
    t.integer "interviews_count", default: 0, null: false
    t.string "shortname"
    t.string "publication_date"
    t.string "workflow_state", default: "public", null: false
    t.string "used_doi_prefix"
    t.string "doi_status"
    t.index ["institution_id"], name: "index_collections_on_institution_id"
    t.index ["project_id"], name: "index_collections_on_project_id"
  end

  create_table "comments", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "author_id"
    t.integer "receiver_id"
    t.integer "ref_id"
    t.string "ref_type"
    t.text "text", size: :medium
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "contribution_type_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "contribution_type_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "label"
    t.index ["contribution_type_id", "locale"], name: "index_contribution_type_translations_on_ass_id_and_locale", unique: true
    t.index ["contribution_type_id"], name: "index_contribution_type_translations_on_contribution_type_id"
    t.index ["locale"], name: "index_contribution_type_translations_on_locale"
  end

  create_table "contribution_types", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "project_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "code"
    t.boolean "use_in_details_view"
    t.integer "order"
    t.boolean "use_in_export", default: false
    t.boolean "display_on_landing_page", default: false, null: false
  end

  create_table "contributions", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "interview_id"
    t.integer "person_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.string "workflow_state", default: "unshared"
    t.string "speaker_designation"
    t.integer "contribution_type_id"
    t.index ["interview_id"], name: "index_contributions_on_interview_id"
  end

  create_table "delayed_jobs", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "priority", default: 0, null: false
    t.integer "attempts", default: 0, null: false
    t.text "handler", size: :long, null: false
    t.text "last_error", size: :long
    t.datetime "run_at", precision: nil
    t.datetime "locked_at", precision: nil
    t.datetime "failed_at", precision: nil
    t.string "locked_by", limit: 255
    t.string "queue", limit: 255
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["priority", "run_at"], name: "delayed_jobs_priority"
  end

  create_table "event_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "event_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "display_date"
    t.index ["event_id", "locale"], name: "index_event_translations_on_ass_id_and_locale", unique: true
    t.index ["event_id"], name: "index_event_translations_on_event_id"
    t.index ["locale"], name: "index_event_translations_on_locale"
  end

  create_table "event_type_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "event_type_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name"
    t.index ["event_type_id", "locale"], name: "index_event_type_translations_on_ass_id_and_locale", unique: true
    t.index ["event_type_id"], name: "index_event_type_translations_on_event_type_id"
    t.index ["locale"], name: "index_event_type_translations_on_locale"
  end

  create_table "event_types", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "code", null: false
    t.bigint "project_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["project_id"], name: "index_event_types_on_project_id"
  end

  create_table "events", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.date "start_date", null: false
    t.date "end_date", null: false
    t.bigint "event_type_id", null: false
    t.string "eventable_type", null: false
    t.bigint "eventable_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["event_type_id"], name: "index_events_on_event_type_id"
    t.index ["eventable_type", "eventable_id"], name: "index_events_on_eventable_type_and_eventable_id"
  end

  create_table "external_link_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "external_link_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "url"
    t.string "name"
    t.index ["external_link_id", "locale"], name: "index_external_link_translations_on_ass_id_and_locale", unique: true
    t.index ["external_link_id"], name: "index_external_link_translations_on_external_link_id"
    t.index ["locale"], name: "index_external_link_translations_on_locale"
  end

  create_table "external_links", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name"
    t.integer "project_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "internal_name"
  end

  create_table "help_text_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "help_text_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.text "text"
    t.string "url"
    t.index ["help_text_id", "locale"], name: "index_help_text_translations_on_ass_id_and_locale", unique: true
    t.index ["help_text_id"], name: "index_help_text_translations_on_help_text_id"
    t.index ["locale"], name: "index_help_text_translations_on_locale"
  end

  create_table "help_texts", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "code", null: false
    t.text "description"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "homepage_block_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "homepage_block_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "heading"
    t.text "text", size: :medium
    t.string "button_primary_label"
    t.string "button_secondary_label"
    t.string "image_alt"
    t.text "button_primary_description", size: :medium
    t.text "button_secondary_description", size: :medium
    t.index ["homepage_block_id"], name: "index_homepage_block_translations_on_homepage_block_id"
    t.index ["locale"], name: "index_homepage_block_translations_on_locale"
  end

  create_table "homepage_blocks", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "instance_setting_id", null: false
    t.string "code", null: false
    t.integer "position", default: 0, null: false
    t.string "button_primary_target", null: false
    t.string "button_secondary_target"
    t.boolean "show_secondary_button", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["instance_setting_id", "code"], name: "index_homepage_blocks_on_instance_setting_id_and_code", unique: true
    t.index ["instance_setting_id"], name: "index_homepage_blocks_on_instance_setting_id"
  end

  create_table "imports", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "importable_id"
    t.string "importable_type", limit: 255
    t.datetime "time", precision: nil
    t.string "migration", limit: 255
    t.string "content", limit: 400
    t.datetime "created_at", precision: nil
    t.index ["importable_id", "importable_type"], name: "index_imports_on_importable_id_and_importable_type", length: { importable_type: 191 }
  end

  create_table "instance_settings", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "singleton_key", default: "default", null: false
    t.bigint "umbrella_project_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["singleton_key"], name: "index_instance_settings_on_singleton_key", unique: true
    t.index ["umbrella_project_id"], name: "index_instance_settings_on_umbrella_project_id"
  end

  create_table "institution_projects", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "institution_id"
    t.integer "project_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "primary", default: false
    t.index ["project_id", "institution_id"], name: "index_institution_projects_on_project_id_and_institution_id"
  end

  create_table "institution_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "institution_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "name"
    t.text "description"
    t.index ["institution_id", "locale"], name: "index_institution_translations_on_ass_id_and_locale", unique: true
    t.index ["institution_id"], name: "index_institution_translations_on_institution_id"
    t.index ["locale"], name: "index_institution_translations_on_locale"
  end

  create_table "institutions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "shortname"
    t.string "street"
    t.string "zip"
    t.string "city"
    t.string "country"
    t.float "latitude"
    t.float "longitude"
    t.string "isil"
    t.string "gnd"
    t.string "website"
    t.integer "parent_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "interviews_count", default: 0, null: false
    t.integer "projects_count", default: 0, null: false
  end

  create_table "interview_languages", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "interview_id", null: false
    t.integer "language_id", null: false
    t.string "spec"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["interview_id", "spec", "language_id"], name: "index_interview_languages_on_interview_spec_language"
  end

  create_table "interview_permissions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "interview_id"
    t.integer "user_id"
    t.string "action_name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "interview_translations", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "locale", limit: 255
    t.text "observations", size: :long
    t.integer "interview_id"
    t.text "description"
    t.text "notes"
    t.index ["interview_id", "locale"], name: "index_interview_translations_on_ass_id_and_locale", unique: true
  end

  create_table "interviews", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "archive_id", limit: 255
    t.integer "collection_id"
    t.decimal "duration", precision: 10, scale: 3
    t.boolean "translated"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.boolean "segmented", default: false
    t.boolean "researched", default: false
    t.boolean "proofread", default: false
    t.string "interview_date", limit: 255
    t.string "still_image_file_name", limit: 255
    t.string "still_image_content_type", limit: 255
    t.integer "still_image_file_size"
    t.datetime "still_image_updated_at", precision: nil
    t.boolean "inferior_quality", default: false
    t.text "original_citation", size: :long
    t.text "translated_citation", size: :long
    t.string "citation_media_id", limit: 255
    t.string "citation_timecode", limit: 18
    t.datetime "indexed_at", precision: nil
    t.string "workflow_state", limit: 255, default: "unshared"
    t.string "doi_status", limit: 255
    t.text "properties", size: :medium
    t.string "media_type"
    t.integer "project_id"
    t.string "signature_original"
    t.integer "registry_references_count", default: 0
    t.string "original_content_type"
    t.integer "startpage_position"
    t.integer "translation_language_id"
    t.boolean "media_missing", default: false, null: false
    t.boolean "transcript_coupled", default: true
    t.text "links"
    t.string "publication_date"
    t.string "used_doi_prefix"
    t.boolean "include_notes_in_transcript_pdf", default: false, null: false
    t.index ["collection_id"], name: "index_interviews_on_collection_id"
    t.index ["created_at"], name: "index_interviews_on_created_at"
    t.index ["media_type"], name: "index_interviews_on_media_type"
    t.index ["project_id", "created_at"], name: "index_interviews_on_project_id_and_created_at"
    t.index ["project_id"], name: "index_interviews_on_project_id"
    t.index ["startpage_position"], name: "index_interviews_on_startpage_position"
    t.index ["workflow_state"], name: "index_interviews_on_workflow_state"
  end

  create_table "language_translations", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "language_id"
    t.string "locale", limit: 255
    t.string "abbreviated", limit: 255
    t.string "name", limit: 255
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["language_id", "locale"], name: "index_language_translations_on_ass_id_and_locale", unique: true
    t.index ["language_id"], name: "index_language_translations_on_language_id"
  end

  create_table "languages", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "code", limit: 255
    t.datetime "updated_at", precision: nil
  end

  create_table "map_section_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "map_section_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "label"
    t.index ["locale"], name: "index_map_section_translations_on_locale"
    t.index ["map_section_id", "locale"], name: "index_map_section_translations_on_ass_id_and_locale", unique: true
    t.index ["map_section_id"], name: "index_map_section_translations_on_map_section_id"
  end

  create_table "map_sections", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name", null: false
    t.decimal "corner1_lat", precision: 10, scale: 6, null: false
    t.decimal "corner1_lon", precision: 10, scale: 6, null: false
    t.decimal "corner2_lat", precision: 10, scale: 6, null: false
    t.decimal "corner2_lon", precision: 10, scale: 6, null: false
    t.integer "order", default: 0, null: false
    t.bigint "project_id", null: false
    t.index ["project_id"], name: "index_map_sections_on_project_id"
  end

  create_table "material_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "material_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "title"
    t.text "description", size: :medium
    t.index ["locale"], name: "index_material_translations_on_locale"
    t.index ["material_id", "locale"], name: "index_material_translations_on_ass_id_and_locale", unique: true
    t.index ["material_id"], name: "index_material_translations_on_material_id"
  end

  create_table "materials", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "attachable_type"
    t.bigint "attachable_id"
    t.string "workflow_state", default: "unshared", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["attachable_type", "attachable_id"], name: "index_materials_on_attachable"
  end

  create_table "media_streams", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "project_id"
    t.string "resolution"
    t.string "path"
    t.string "media_type"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "metadata_field_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "metadata_field_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "label"
    t.index ["locale"], name: "index_metadata_field_translations_on_locale"
    t.index ["metadata_field_id", "locale"], name: "index_metadata_field_translations_on_ass_id_and_locale", unique: true
    t.index ["metadata_field_id"], name: "index_metadata_field_translations_on_metadata_field_id"
  end

  create_table "metadata_fields", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "project_id"
    t.string "name"
    t.boolean "use_as_facet"
    t.boolean "use_in_results_table"
    t.boolean "use_in_details_view"
    t.boolean "display_on_landing_page"
    t.string "ref_object_type"
    t.string "source"
    t.string "label"
    t.string "values"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "registry_reference_type_id"
    t.float "list_columns_order", default: 1.0
    t.float "facet_order", default: 1.0
    t.boolean "use_in_map_search"
    t.boolean "use_in_results_list"
    t.string "map_color", default: "#1c2d8f"
    t.boolean "use_in_metadata_import", default: false
    t.integer "event_type_id"
    t.string "eventable_type"
    t.index ["ref_object_type", "use_in_map_search"], name: "index_metadata_fields_on_ref_object_type_and_use_in_map_search"
  end

  create_table "norm_data", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "nid"
    t.integer "registry_entry_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "norm_data_provider_id"
  end

  create_table "norm_data_providers", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name"
    t.string "api_name"
    t.string "url_without_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "normdata_api_statistics", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "search_term"
    t.string "saved_entry"
    t.integer "registry_entry_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "oauth_access_grants", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "resource_owner_id", null: false
    t.bigint "application_id", null: false
    t.string "token", null: false
    t.integer "expires_in", null: false
    t.text "redirect_uri", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "revoked_at", precision: nil
    t.string "scopes", default: "", null: false
    t.index ["application_id"], name: "index_oauth_access_grants_on_application_id"
    t.index ["resource_owner_id"], name: "index_oauth_access_grants_on_resource_owner_id"
    t.index ["token"], name: "index_oauth_access_grants_on_token", unique: true
  end

  create_table "oauth_access_tokens", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "resource_owner_id"
    t.bigint "application_id"
    t.string "token", null: false
    t.string "refresh_token"
    t.integer "expires_in"
    t.datetime "revoked_at", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.string "scopes"
    t.index ["application_id"], name: "index_oauth_access_tokens_on_application_id"
    t.index ["refresh_token"], name: "index_oauth_access_tokens_on_refresh_token", unique: true
    t.index ["resource_owner_id"], name: "index_oauth_access_tokens_on_resource_owner_id"
    t.index ["token"], name: "index_oauth_access_tokens_on_token", unique: true
  end

  create_table "oauth_applications", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name", null: false
    t.string "uid", null: false
    t.string "secret", null: false
    t.text "redirect_uri"
    t.string "scopes", default: "", null: false
    t.boolean "confidential", default: true, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["uid"], name: "index_oauth_applications_on_uid", unique: true
  end

  create_table "oauth_openid_requests", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "access_grant_id", null: false
    t.string "nonce", null: false
    t.index ["access_grant_id"], name: "index_oauth_openid_requests_on_access_grant_id"
  end

  create_table "people", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "date_of_birth", limit: 255
    t.string "gender", limit: 255
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "typology", limit: 255
    t.string "properties"
    t.integer "project_id"
    t.integer "registry_references_count", default: 0
    t.integer "title"
    t.boolean "use_pseudonym", default: false, null: false
  end

  create_table "permissions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "klass", limit: 255
    t.string "action_name", limit: 255
    t.text "desc", size: :long
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "name", limit: 255
  end

  create_table "person_translations", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "person_id", null: false
    t.string "locale", limit: 255, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "first_name", limit: 255
    t.string "last_name", limit: 255
    t.string "birth_name", limit: 255
    t.string "other_first_names", limit: 255
    t.string "alias_names", limit: 255
    t.text "description"
    t.string "pseudonym_first_name", default: "", null: false
    t.string "pseudonym_last_name", default: "", null: false
    t.index ["locale"], name: "index_person_translations_on_locale", length: 191
    t.index ["person_id", "locale"], name: "index_person_translations_on_ass_id_and_locale", unique: true
    t.index ["person_id"], name: "index_person_translations_on_person_id"
  end

  create_table "photo_translations", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "photo_id"
    t.string "locale", limit: 255
    t.text "caption", size: :long
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.string "date"
    t.string "place"
    t.string "photographer"
    t.string "license"
    t.index ["photo_id", "locale"], name: "index_photo_translations_on_ass_id_and_locale", unique: true
    t.index ["photo_id"], name: "index_photo_translations_on_photo_id"
  end

  create_table "photos", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "interview_id"
    t.string "photo_file_name", limit: 255
    t.string "photo_content_type", limit: 255
    t.integer "photo_file_size"
    t.datetime "updated_at", precision: nil
    t.string "workflow_state", limit: 255
    t.string "public_id"
  end

  create_table "project_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "project_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "name"
    t.text "introduction", size: :medium
    t.text "more_text", size: :medium
    t.text "landing_page_text", size: :medium
    t.string "display_name"
    t.text "media_missing_text"
    t.text "restricted_landing_page_text"
    t.index ["locale"], name: "index_project_translations_on_locale"
    t.index ["project_id", "locale"], name: "index_project_translations_on_ass_id_and_locale", unique: true
    t.index ["project_id"], name: "index_project_translations_on_project_id"
  end

  create_table "projects", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "available_locales"
    t.string "default_locale"
    t.string "view_modes"
    t.string "upload_types"
    t.string "shortname"
    t.string "domain"
    t.string "archive_domain"
    t.string "contact_email"
    t.boolean "has_newsletter"
    t.boolean "is_catalog"
    t.text "hidden_registry_entry_ids"
    t.string "pdf_registry_entry_ids"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "fullname_on_landing_page"
    t.string "primary_color"
    t.string "secondary_color"
    t.string "editorial_color"
    t.boolean "has_map"
    t.integer "aspect_x", default: 16
    t.integer "aspect_y", default: 9
    t.integer "archive_id_number_length"
    t.string "hidden_transcript_registry_entry_ids"
    t.boolean "display_ohd_link", default: false
    t.integer "default_search_order", default: 1, null: false
    t.string "logged_out_visible_registry_entry_ids"
    t.string "workflow_state", default: "public", null: false
    t.boolean "show_preview_img", default: false
    t.boolean "grant_project_access_instantly", default: false
    t.boolean "grant_access_without_login", default: false
    t.boolean "show_legend", default: true
    t.date "live_since"
    t.integer "analytics_site_id"
    t.integer "interviews_count", default: 0, null: false
    t.string "publication_date"
    t.string "used_doi_prefix"
    t.string "doi_status"
    t.string "display_shortname"
    t.boolean "show_references_wo_login_in_map_or_fulltext_search", default: true, null: false
    t.index ["workflow_state"], name: "index_projects_on_workflow_state"
  end

  create_table "registry_entries", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "code", limit: 255
    t.string "desc", limit: 255
    t.string "latitude", limit: 255
    t.string "longitude", limit: 255
    t.string "workflow_state", limit: 255, null: false
    t.boolean "list_priority"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.integer "registry_references_count", default: 0
    t.integer "children_count", default: 0
    t.integer "parents_count", default: 0
    t.integer "project_id"
    t.boolean "has_geo_coords"
    t.index ["code"], name: "index_registry_entries_on_code", length: 50
    t.index ["has_geo_coords"], name: "index_registry_entries_on_has_geo_coords"
    t.index ["project_id"], name: "index_registry_entries_on_project_id"
  end

  create_table "registry_entry_relations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "registry_entry_id"
    t.integer "related_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "registry_entry_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "registry_entry_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.text "notes"
    t.index ["locale"], name: "index_registry_entry_translations_on_locale"
    t.index ["registry_entry_id", "locale"], name: "index_registry_entry_translations_on_ass_id_and_locale", unique: true
    t.index ["registry_entry_id"], name: "index_registry_entry_translations_on_registry_entry_id"
  end

  create_table "registry_hierarchies", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "ancestor_id", null: false
    t.integer "descendant_id", null: false
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["ancestor_id", "descendant_id"], name: "index_registry_hierarchies_on_ancestor_id_and_descendant_id", unique: true
    t.index ["ancestor_id"], name: "index_registry_hierarchies_on_ancestor_id"
    t.index ["descendant_id"], name: "index_registry_hierarchies_on_descendant_id"
  end

  create_table "registry_name_translations", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "registry_name_id", null: false
    t.string "locale", limit: 255, null: false
    t.text "descriptor", size: :long
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["descriptor"], name: "index_registry_name_translations_on_descriptor", length: 191
    t.index ["registry_name_id", "locale"], name: "index_registry_name_translations_on_ass_id_and_locale", unique: true
    t.index ["registry_name_id", "locale"], name: "index_registry_name_translations_on_registry_name_id_and_locale", unique: true, length: { locale: 191 }
    t.index ["registry_name_id"], name: "index_registry_name_translations_on_registry_name_id"
  end

  create_table "registry_name_type_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "registry_name_type_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name"
    t.index ["locale"], name: "index_registry_name_type_translations_on_locale"
    t.index ["registry_name_type_id", "locale"], name: "index_registry_name_type_translations_on_ass_id_and_locale", unique: true
    t.index ["registry_name_type_id"], name: "index_registry_name_type_translations_on_registry_name_type_id"
  end

  create_table "registry_name_types", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "code", limit: 255
    t.integer "order_priority"
    t.boolean "allows_multiple"
    t.boolean "mandatory"
    t.datetime "updated_at", precision: nil
    t.datetime "created_at", precision: nil
    t.integer "project_id"
  end

  create_table "registry_names", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "registry_entry_id", null: false
    t.integer "registry_name_type_id", null: false
    t.integer "name_position", null: false
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["registry_entry_id"], name: "index_registry_names_on_registry_entry_id"
  end

  create_table "registry_reference_type_translations", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "registry_reference_type_id"
    t.string "locale", limit: 255
    t.string "name", limit: 255
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["registry_reference_type_id", "locale"], name: "index_registry_reference_type_translations_on_ass_id_and_locale", unique: true
    t.index ["registry_reference_type_id"], name: "index_959822146554d9dfd5d5530d45b5cafb8c7d4067"
  end

  create_table "registry_reference_types", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "registry_entry_id"
    t.string "code", limit: 255
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.boolean "children_only", default: false
    t.boolean "use_in_transcript", default: false
    t.integer "project_id"
    t.index ["code"], name: "index_registry_reference_types_on_code", length: 50
  end

  create_table "registry_references", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "registry_entry_id", null: false
    t.integer "ref_object_id", null: false
    t.string "ref_object_type", limit: 255, null: false
    t.integer "registry_reference_type_id"
    t.integer "ref_position", null: false
    t.string "original_descriptor", limit: 1000
    t.string "ref_details", limit: 1000
    t.string "ref_comments", limit: 1000
    t.string "ref_info", limit: 1000
    t.string "workflow_state", limit: 255, null: false
    t.integer "interview_id", null: false
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.string "archive_id"
    t.index ["interview_id"], name: "index_registry_references_on_interview_id"
    t.index ["ref_object_id"], name: "index_registry_references_on_ref_object_id"
    t.index ["ref_object_type", "registry_entry_id", "interview_id"], name: "index_registry_references_on_type_entry_interview"
    t.index ["ref_object_type"], name: "index_registry_references_on_ref_object_type"
    t.index ["registry_entry_id"], name: "index_registry_references_on_registry_entry_id"
  end

  create_table "role_permissions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "role_id"
    t.bigint "permission_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["permission_id"], name: "index_role_permissions_on_permission_id"
    t.index ["role_id"], name: "index_role_permissions_on_role_id"
  end

  create_table "role_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "role_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name"
    t.index ["locale"], name: "index_role_translations_on_locale"
    t.index ["role_id", "locale"], name: "index_role_translations_on_ass_id_and_locale", unique: true
    t.index ["role_id"], name: "index_role_translations_on_role_id"
  end

  create_table "roles", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.text "desc", size: :long
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "project_id"
  end

  create_table "segment_translations", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "segment_id"
    t.string "locale", limit: 255
    t.string "subheading", limit: 255
    t.string "mainheading", limit: 255
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.text "text", size: :medium
    t.index ["segment_id", "locale"], name: "index_segment_translations_on_ass_id_and_locale", unique: true
    t.index ["segment_id"], name: "index_segment_translations_on_segment_id"
  end

  create_table "segments", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "tape_id"
    t.string "media_id", limit: 255
    t.string "timecode", limit: 255
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.decimal "duration", precision: 8, scale: 3
    t.integer "sequence_number"
    t.integer "tape_number"
    t.string "speaker", limit: 255
    t.boolean "speaker_change", default: false
    t.boolean "chapter_change", default: false
    t.string "section", limit: 255
    t.integer "interview_id"
    t.integer "speaker_id"
    t.integer "registry_references_count", default: 0
    t.integer "annotations_count", default: 0
    t.boolean "has_heading", default: false
    t.index ["interview_id"], name: "index_segments_on_interview_id"
    t.index ["media_id"], name: "index_segments_on_media_id", length: 191
    t.index ["speaker_id"], name: "index_segments_on_speaker_id"
    t.index ["tape_id"], name: "index_segments_on_tape_id"
    t.index ["timecode"], name: "index_segments_on_timecode"
  end

  create_table "sessions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "session_id", null: false
    t.text "data"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id"
    t.index ["session_id"], name: "index_sessions_on_session_id", unique: true
    t.index ["updated_at"], name: "index_sessions_on_updated_at"
  end

  create_table "taggings", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "tag_id"
    t.integer "taggable_id"
    t.string "taggable_type", limit: 255
    t.datetime "created_at", precision: nil
    t.index ["tag_id"], name: "index_taggings_on_tag_id"
    t.index ["taggable_id", "taggable_type"], name: "index_taggings_on_taggable_id_and_taggable_type", length: { taggable_type: 191 }
  end

  create_table "tags", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name", limit: 255
  end

  create_table "tapes", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "interview_id"
    t.string "media_id", limit: 255
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.boolean "video"
    t.integer "duration"
    t.string "workflow_state", limit: 255, default: "digitized"
    t.string "filename", limit: 255
    t.integer "time_shift", default: 0
    t.integer "number", default: 1
    t.index ["workflow_state"], name: "index_tapes_on_workflow_state", length: 191
  end

  create_table "task_type_permissions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "task_type_id"
    t.bigint "permission_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["permission_id"], name: "index_task_type_permissions_on_permission_id"
    t.index ["task_type_id"], name: "index_task_type_permissions_on_task_type_id"
  end

  create_table "task_type_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "task_type_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "label"
    t.index ["locale"], name: "index_task_type_translations_on_locale"
    t.index ["task_type_id", "locale"], name: "index_task_type_translations_on_ass_id_and_locale", unique: true
    t.index ["task_type_id"], name: "index_task_type_translations_on_task_type_id"
  end

  create_table "task_types", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "key"
    t.string "abbreviation"
    t.boolean "use"
    t.integer "project_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "tasks", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.text "desc", size: :long
    t.string "workflow_state", limit: 255
    t.bigint "user_id"
    t.bigint "supervisor_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "name", limit: 255
    t.integer "task_type_id"
    t.integer "interview_id"
    t.datetime "assigned_to_user_at", precision: nil
    t.datetime "assigned_to_supervisor_at", precision: nil
    t.datetime "started_at", precision: nil
    t.datetime "finished_at", precision: nil
    t.datetime "cleared_at", precision: nil
    t.datetime "restarted_at", precision: nil
    t.index ["supervisor_id"], name: "index_tasks_on_supervisor_id"
    t.index ["user_id"], name: "index_tasks_on_user_id"
  end

  create_table "text_materials", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "interview_id"
    t.string "document_type", limit: 255
    t.string "document_file_name", limit: 255
    t.string "document_content_type", limit: 255
    t.integer "document_file_size"
    t.string "locale", limit: 5, default: "de", null: false
    t.index ["interview_id", "document_type", "locale"], name: "index_text_materials_unique_document", unique: true, length: { document_type: 191 }
  end

  create_table "text_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "text_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.text "text", size: :medium
    t.index ["locale"], name: "index_text_translations_on_locale"
    t.index ["text_id", "locale"], name: "index_text_translations_on_ass_id_and_locale", unique: true
    t.index ["text_id"], name: "index_text_translations_on_text_id"
  end

  create_table "texts", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "code"
    t.integer "project_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "translation_value_translations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "translation_value_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "value", size: :medium
    t.index ["locale"], name: "index_translation_value_translations_on_locale"
    t.index ["translation_value_id", "locale"], name: "index_translation_value_translations_on_ass_id_and_locale", unique: true
    t.index ["translation_value_id"], name: "index_translation_value_translations_on_translation_value_id"
  end

  create_table "translation_values", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "used", default: 0
    t.index ["key"], name: "index_translation_values_on_key"
  end

  create_table "uploaded_files", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "locale"
    t.string "type"
    t.string "ref_type"
    t.integer "ref_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "href"
    t.string "title"
  end

  create_table "usage_reports", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "ip", limit: 255
    t.string "action", limit: 255, null: false
    t.string "resource_id", limit: 20
    t.integer "user_id"
    t.string "query", limit: 100
    t.string "facets", limit: 300
    t.datetime "logged_at", precision: nil, null: false
    t.datetime "created_at", precision: nil
  end

  create_table "user_contents", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "user_id"
    t.string "id_hash", limit: 255
    t.string "title", limit: 255
    t.string "description", limit: 300
    t.string "interview_references", limit: 255
    t.string "properties", limit: 500
    t.string "link_url", limit: 255
    t.string "type", limit: 255, null: false
    t.boolean "shared", default: false
    t.boolean "persistent"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.integer "reference_id"
    t.string "reference_type", limit: 255
    t.integer "position", default: 1
    t.string "workflow_state", limit: 255, default: "private"
    t.datetime "submitted_at", precision: nil
    t.datetime "published_at", precision: nil
    t.string "media_id", limit: 255
    t.integer "project_id"
    t.index ["media_id"], name: "index_user_contents_on_media_id", length: 191
    t.index ["type", "id_hash"], name: "index_user_contents_on_type_and_id_hash", length: 191
    t.index ["user_id"], name: "index_user_contents_on_user_id"
  end

  create_table "user_projects", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "project_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.datetime "activated_at", precision: nil
    t.string "workflow_state"
    t.text "mail_text"
    t.datetime "processed_at"
    t.datetime "terminated_at"
    t.integer "user_id"
    t.boolean "tos_agreement", default: false
    t.boolean "receive_newsletter", default: false
    t.string "pre_access_location"
    t.text "specification"
    t.text "research_intentions"
  end

  create_table "user_registrations", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "first_name", limit: 255
    t.string "last_name", limit: 255
    t.string "email", limit: 255
    t.boolean "tos_agreement"
    t.text "application_info", size: :medium
    t.datetime "created_at", precision: nil
    t.datetime "activated_at", precision: nil
    t.integer "user_account_id"
    t.datetime "processed_at", precision: nil
    t.string "default_locale", limit: 255
    t.boolean "receive_newsletter"
    t.boolean "priv_agreement", default: false
    t.datetime "updated_at", precision: nil
    t.string "workflow_state"
    t.index ["email"], name: "index_user_registrations_on_workflow_state_and_email", length: 191
  end

  create_table "user_roles", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "user_id"
    t.bigint "role_id"
    t.datetime "updated_at", precision: nil
    t.datetime "created_at", precision: nil
    t.index ["role_id"], name: "index_user_roles_on_role_id"
    t.index ["user_id"], name: "index_user_roles_on_user_id"
  end

  create_table "users", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "email", limit: 255, default: "", null: false
    t.string "encrypted_password", limit: 128, default: "", null: false
    t.string "password_salt", limit: 255, default: "", null: false
    t.string "reset_password_token", limit: 255
    t.string "confirmation_token", limit: 255
    t.datetime "confirmed_at", precision: nil
    t.datetime "confirmation_sent_at", precision: nil
    t.integer "sign_in_count", default: 0
    t.datetime "current_sign_in_at", precision: nil
    t.datetime "last_sign_in_at", precision: nil
    t.string "current_sign_in_ip", limit: 255
    t.string "last_sign_in_ip", limit: 255
    t.string "login", limit: 255
    t.datetime "reset_password_sent_at", precision: nil
    t.string "unconfirmed_email", limit: 255
    t.boolean "admin"
    t.string "first_name"
    t.string "last_name"
    t.string "appellation"
    t.string "job_description"
    t.string "research_intentions"
    t.text "specification", size: :medium
    t.string "organization"
    t.string "homepage"
    t.string "street"
    t.string "zipcode"
    t.string "city"
    t.string "state"
    t.string "country"
    t.datetime "tos_agreed_at", precision: nil
    t.string "gender"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.boolean "priv_agreement"
    t.boolean "tos_agreement"
    t.string "default_locale"
    t.text "mail_text", size: :medium
    t.datetime "processed_at", precision: nil
    t.boolean "anonymized", default: false
    t.string "workflow_state", default: "created"
    t.string "pre_register_location"
    t.boolean "do_not_track", default: false, null: false
    t.string "otp_secret"
    t.integer "consumed_timestep"
    t.boolean "otp_required_for_login"
    t.datetime "changed_to_otp_at"
    t.string "email_otp_secret"
    t.datetime "email_otp_sent_at"
    t.boolean "passkey_required_for_login", default: false, null: false
    t.datetime "changed_to_passkey_at"
    t.integer "failed_attempts", default: 0, null: false
    t.datetime "locked_at"
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true, length: 191
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true, length: 191
  end

  create_table "webauthn_credentials", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "external_id", null: false
    t.string "public_key", null: false
    t.string "nickname"
    t.bigint "sign_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["external_id"], name: "index_webauthn_credentials_on_external_id", unique: true
  end

  create_table "workflow_comments", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "interview_id", null: false
    t.integer "user_id", null: false
    t.integer "parent_id"
    t.string "workflow_type", limit: 255, null: false
    t.boolean "public", default: true
    t.text "comment", size: :long
    t.string "user_initials", limit: 4
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["interview_id", "parent_id"], name: "index_workflow_comments_on_interview_id_and_parent_id"
    t.index ["interview_id", "public"], name: "index_workflow_comments_on_interview_id_and_public"
    t.index ["interview_id"], name: "index_workflow_comments_on_interview_id"
  end

  add_foreign_key "access_configs", "projects"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "archiving_batches", "projects"
  add_foreign_key "event_types", "projects"
  add_foreign_key "homepage_blocks", "instance_settings"
  add_foreign_key "instance_settings", "projects", column: "umbrella_project_id"
  add_foreign_key "map_sections", "projects"
  add_foreign_key "oauth_access_grants", "oauth_applications", column: "application_id"
  add_foreign_key "oauth_openid_requests", "oauth_access_grants", column: "access_grant_id", on_delete: :cascade
end
