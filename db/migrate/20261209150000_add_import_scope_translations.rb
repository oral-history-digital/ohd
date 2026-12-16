# frozen_string_literal: true

# Explains replacement and update scope before transcript and edit-table imports.
class AddImportScopeTranslations < ActiveRecord::Migration[8.1]
  TRANSLATIONS = {
    'transcript_update' => {
      en: 'Updates matching segments and creates missing segments on the selected tape. ' \
          'Existing segments absent from the file and texts in other languages are retained.',
      de: 'Aktualisiert passende Segmente und legt fehlende Segmente auf dem ausgewählten Band an. ' \
          'Vorhandene Segmente, die in der Datei fehlen, sowie Texte in anderen Sprachen bleiben erhalten.'
    },
    'transcript_replace' => {
      en: 'Deletes all segments on the selected tape, including their timecodes, speaker assignments, ' \
          'texts in all languages, headings, keywords, and annotations. ' \
          'Only content supplied by this upload is recreated. Other tapes are retained.',
      de: 'Löscht alle Segmente des ausgewählten Bandes einschließlich ihrer Timecodes, Sprecherzuordnungen, ' \
          'Texte in allen Sprachen, Überschriften, Schlagwörter und Anmerkungen. ' \
          'Nur Inhalte dieses Uploads werden neu angelegt. Andere Bänder bleiben erhalten.'
    },
    'edit_table_replace' => {
      en: 'Replaces all tapes and segments of this interview, including texts in all languages, ' \
          'headings, keywords, and annotations. Only content supplied by the file is recreated. ' \
          'Content missing from the file is deleted.',
      de: 'Ersetzt alle Bänder und Segmente dieses Interviews einschließlich der Texte in allen Sprachen, ' \
          'Überschriften, Schlagwörter und Anmerkungen. Nur Inhalte der Datei werden neu angelegt. ' \
          'Inhalte, die in der Datei fehlen, werden gelöscht.'
    },
    'edit_table_references' => {
      en: 'Retains existing tapes, segments, timecodes, speaker assignments, texts in all languages, ' \
          'and annotations. Applies the supplied headings and register links to matching segments.',
      de: 'Behält vorhandene Bänder, Segmente, Timecodes, Sprecherzuordnungen, Texte in allen Sprachen ' \
          'und Anmerkungen bei. Übernimmt die angegebenen Überschriften und Registerverknüpfungen ' \
          'für passende Segmente.'
    }
  }.freeze

  # Stores localized explanations for each import mode.
  # @return [void]
  def up
    TRANSLATIONS.each do |code, translations|
      TranslationValue.create_or_update_for_key("import_validation.scope.#{code}", translations)
    end
  end

  # Removes the import scope explanations.
  # @return [void]
  def down
    TranslationValue.where(key: TRANSLATIONS.keys.map { |code| "import_validation.scope.#{code}" }).destroy_all
  end
end
