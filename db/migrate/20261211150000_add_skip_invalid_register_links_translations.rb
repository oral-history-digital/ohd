# frozen_string_literal: true

# Explains optional register-link omission in the import form, pre-check, and completion email.
class AddSkipInvalidRegisterLinksTranslations < ActiveRecord::Migration[8.1]
  # rubocop:disable Style/FormatStringToken -- Shared runtime interpolation syntax.
  TRANSLATIONS = {
    'activerecord.attributes.edit_table.skip_invalid_register_links' => {
      en: 'Skip invalid register links',
      de: 'Ungültige Registerverknüpfungen überspringen'
    },
    'import_edit_table.skip_invalid_register_links' => {
      en: 'Omits links whose IDs do not identify an entry in this project. ' \
          'Valid links and other content are imported. ' \
          'Skipped links are listed in the completion email.',
      de: 'Lässt Verknüpfungen aus, deren IDs zu keinem Eintrag in diesem Projekt gehören. ' \
          'Gültige Verknüpfungen und andere Inhalte werden importiert. ' \
          'Ausgelassene Verknüpfungen stehen in der Abschluss-E-Mail.'
    },
    'import_validation.registry.entries_skipped' => {
      en: 'Skipped %{count} register links whose IDs do not identify an entry in this project: %{ids}.',
      de: '%{count} Registerverknüpfungen übersprungen, deren IDs zu keinem Eintrag in diesem Projekt gehören: %{ids}.'
    },
    'import_validation.registry.skipped_summary' => {
      en: 'Import completed with skipped register links. Total omitted: %{count}.',
      de: 'Import mit ausgelassenen Registerverknüpfungen abgeschlossen. Insgesamt ausgelassen: %{count}.'
    }
  }.freeze
  # rubocop:enable Style/FormatStringToken

  # Stores localized skip controls and omission reports.
  # @return [void]
  def up
    TRANSLATIONS.each { |key, translations| TranslationValue.create_or_update_for_key(key, translations) }
  end

  # Removes the skip controls and omission reports.
  # @return [void]
  def down
    TranslationValue.where(key: TRANSLATIONS.keys).destroy_all
  end
end
