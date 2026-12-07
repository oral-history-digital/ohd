# frozen_string_literal: true

# Adds runtime diagnostics for unrecognized, ambiguous, and inconsistent CSV delimiters.
class AddImportCsvDelimiterTranslations < ActiveRecord::Migration[8.1]
  TRANSLATIONS = {
    'file.csv_delimiter' => {
      en: 'The CSV columns could not be recognized. Use tabs, semicolons, or commas as delimiters. ' \
          'Check the delimiter and required column headings, or use the import template.',
      de: 'Die CSV-Spalten konnten nicht erkannt werden. ' \
          'Verwenden Sie Tabulatoren, Semikolons oder Kommas als Trennzeichen. ' \
          'Prüfen Sie das Trennzeichen und die erforderlichen Spaltenüberschriften ' \
          'oder verwenden Sie die Importvorlage.'
    },
    'file.csv_inconsistent_delimiter' => {
      en: 'The CSV header and data rows use different or mixed delimiters. ' \
          'Use the same delimiter (tab, semicolon, or comma) throughout the file, including the header.',
      de: 'Die CSV-Kopfzeile und Datenzeilen verwenden unterschiedliche oder gemischte Trennzeichen. ' \
          'Verwenden Sie in der gesamten Datei einschließlich der Kopfzeile dasselbe Trennzeichen ' \
          '(Tabulator, Semikolon oder Komma).'
    },
    'file.csv_ambiguous_delimiter' => {
      en: 'More than one CSV delimiter matches the required column headings. ' \
          'Use a single delimiter consistently throughout the file and upload it again.',
      de: 'Mehrere CSV-Trennzeichen passen zu den erforderlichen Spaltenüberschriften. ' \
          'Verwenden Sie in der gesamten Datei ein einheitliches Trennzeichen und laden Sie sie erneut hoch.'
    }
  }.freeze

  # Stores delimiter guidance for pre-checks and import error emails.
  # @return [void]
  def up
    TRANSLATIONS.each do |code, translations|
      value = TranslationValue.find_or_create_by!(key: "import_validation.#{code}")
      translations.each do |locale, text|
        value.translations.find_or_initialize_by(locale: locale).update!(value: text)
      end
    end
  end

  # Removes only the diagnostics introduced by this migration.
  # @return [void]
  def down
    TranslationValue.where(key: TRANSLATIONS.keys.map { |code| "import_validation.#{code}" }).destroy_all
  end
end
