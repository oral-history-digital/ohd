# frozen_string_literal: true

# Adds an advisory warning for edit-table rows returning to an earlier tape.
class AddImportTapeOrderWarning < ActiveRecord::Migration[8.1]
  # Stores localized tape-order guidance.
  # @return [void]
  def up
    # rubocop:disable Style/FormatStringToken -- Shared runtime interpolation syntax.
    translations = {
      en: 'This row follows tape %{previous}. Not all rows are ordered by tape number. ' \
          'If this was intentional, it is not a problem. Each segment is matched to the tape specified in its row. ' \
          'But check that the tape numbers are correct.',
      de: 'Diese Zeile folgt auf Band %{previous}. Nicht alle Zeilen sind nach Bandnummer sortiert. ' \
          'Wenn dies beabsichtigt war, ist es kein Problem. Jedes Segment wird dem in seiner Zeile angegebenen Band ' \
          'zugeordnet. Aber prüfen Sie die Bandnummern.'
    }
    TranslationValue.create_or_update_for_key('import_validation.plausibility.tape_order', translations)
    # rubocop:enable Style/FormatStringToken
  end

  # Removes the tape-order warning.
  # @return [void]
  def down
    TranslationValue.where(key: 'import_validation.plausibility.tape_order').destroy_all
  end
end
