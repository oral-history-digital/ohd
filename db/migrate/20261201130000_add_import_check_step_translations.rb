# frozen_string_literal: true

# Adds runtime messages for the separate import check and upload steps.
class AddImportCheckStepTranslations < ActiveRecord::Migration[8.1]
  TRANSLATIONS = {
    'check_file' => {
      en: 'Check uploaded file',
      de: 'Hochgeladene Datei prüfen'
    },
    'valid' => {
      en: 'The check found no errors. You can now start the import.',
      de: 'Die Prüfung hat keine Fehler gefunden. Sie können den Import jetzt starten.'
    }
  }.freeze

  # Stores the check button label and successful validation feedback.
  # @return [void]
  def up
    TRANSLATIONS.each do |code, translations|
      value = TranslationValue.find_or_create_by!(key: "import_validation.#{code}")
      translations.each do |locale, text|
        value.translations.find_or_initialize_by(locale: locale).update!(value: text)
      end
    end
  end

  # Removes only the messages introduced by this migration.
  # @return [void]
  def down
    TranslationValue.where(key: TRANSLATIONS.keys.map { |code| "import_validation.#{code}" }).destroy_all
  end
end
