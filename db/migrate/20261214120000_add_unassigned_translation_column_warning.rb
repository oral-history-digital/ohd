# frozen_string_literal: true

# Explains why an edit-table translation column is ignored without a language assignment.
class AddUnassignedTranslationColumnWarning < ActiveRecord::Migration[8.1]
  # Stores localized guidance for ignored translation columns.
  # @return [void]
  def up
    # rubocop:disable Style/FormatStringToken -- Shared runtime interpolation syntax.
    translations = {
      en: 'The column "%{column}" is ignored because "%{language}" is not assigned as a translation language ' \
          'of this interview. To import its text, assign the language as a translation language, ' \
          'then check the file again. A second spoken language assignment is not sufficient.',
      de: 'Die Spalte „%{column}“ wird ignoriert, weil "%{language}" diesem Interview nicht als Übersetzungssprache ' \
          'zugeordnet ist. Ordnen Sie die Sprache als Übersetzungssprache zu und prüfen Sie ' \
          'die Datei erneut, um die Texte zu importieren. Die Zuordnung als zweite Interviewsprache reicht nicht aus.'
    }
    TranslationValue.create_or_update_for_key('import_validation.translation.unassigned_language', translations)
    # rubocop:enable Style/FormatStringToken
  end

  # Removes the ignored-column guidance.
  # @return [void]
  def down
    TranslationValue.where(key: 'import_validation.translation.unassigned_language').destroy_all
  end
end
