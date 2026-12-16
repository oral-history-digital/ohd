# frozen_string_literal: true

# Adds a grouped, non-blocking warning for incomplete edit-table translations.
class AddMissingTranslationImportWarning < ActiveRecord::Migration[8.1]
  # Stores localized translation-completeness warnings.
  # @return [void]
  def up
    # rubocop:disable Style/FormatStringToken -- Shared runtime interpolation syntax.
    translations = {
      en: 'Missing translations for %{language}: %{count} segments contain original text but no translation. ' \
          'Affected rows (up to 10 shown): %{rows}. You can still import the file.',
      de: 'Fehlende Übersetzungen für %{language}: %{count} Segmente enthalten Originaltext, aber keine Übersetzung. ' \
          'Betroffene Zeilen (maximal 10 angezeigt): %{rows}. Sie können die Datei trotzdem importieren.'
    }
    TranslationValue.create_or_update_for_key('import_validation.plausibility.missing_translations', translations)
    # rubocop:enable Style/FormatStringToken
  end

  # Removes the translation-completeness warning.
  # @return [void]
  def down
    TranslationValue.where(key: 'import_validation.plausibility.missing_translations').destroy_all
  end
end
