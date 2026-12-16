# frozen_string_literal: true

# Explains duplicate edit-table columns that map to the same field through translated aliases.
class AddAmbiguousImportHeaderMessage < ActiveRecord::Migration[8.1]
  # Stores localized guidance for duplicate header aliases.
  # @return [void]
  def up
    # rubocop:disable Style/FormatStringToken -- Shared runtime interpolation syntax.
    translations = {
      en: 'Multiple columns match "%{column}". Keep only one column for this field, ' \
          'even when headings use different languages.',
      de: 'Mehrere Spalten entsprechen „%{column}“. Behalten Sie nur eine Spalte für dieses Feld, ' \
          'auch wenn die Überschriften in verschiedenen Sprachen vorliegen.'
    }
    TranslationValue.create_or_update_for_key('import_validation.file.ambiguous_header', translations)
    # rubocop:enable Style/FormatStringToken
  end

  # Removes the duplicate-header guidance.
  # @return [void]
  def down
    TranslationValue.where(key: 'import_validation.file.ambiguous_header').destroy_all
  end
end
