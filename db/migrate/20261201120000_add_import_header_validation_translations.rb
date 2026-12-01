# frozen_string_literal: true

# Adds runtime diagnostics for required import column headings.
class AddImportHeaderValidationTranslations < ActiveRecord::Migration[8.1]
  # Stores the missing-column message in the supported interface languages.
  # @return [void]
  def up
    value = TranslationValue.find_or_create_by!(key: 'import_validation.file.missing_header')
    # Runtime translations use %{name} interpolation in both Ruby and JavaScript.
    # rubocop:disable Style/FormatStringToken
    {
      en: 'Required column heading missing: %{column}. ' \
          'Use the import template or correct the column heading. Extra columns are allowed.',
      de: 'Erforderliche Spaltenüberschrift fehlt: %{column}. ' \
          'Verwenden Sie die Importvorlage oder korrigieren Sie die Spaltenüberschrift. ' \
          'Zusätzliche Spalten sind erlaubt.'
    }.each do |locale, text|
      value.translations.find_or_initialize_by(locale: locale).update!(value: text)
    end
    # rubocop:enable Style/FormatStringToken
  end

  # Removes the diagnostic introduced by this migration.
  # @return [void]
  def down
    TranslationValue.where(key: 'import_validation.file.missing_header').destroy_all
  end
end
