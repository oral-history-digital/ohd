# frozen_string_literal: true

# Explains when a transcript or edit table is uploaded to the other importer.
class AddWrongImportFileMessages < ActiveRecord::Migration[8.1]
  # Stores actionable guidance in the runtime translation database.
  # @return [void]
  def up
    TranslationValue.create_or_update_for_key('import_validation.file.edit_table_in_transcript', {
      en: 'This file appears to be an edit table. Please use the edit-table import. ' \
          'Transcript import processes one tape at a time.',
      de: 'Diese Datei scheint eine Erschließungstabelle zu sein. Bitte verwenden Sie den Import für ' \
          'Erschließungstabellen. Der Transkriptimport verarbeitet nur ein Band.'
    })
    TranslationValue.create_or_update_for_key('import_validation.file.transcript_in_edit_table', {
      en: 'This file appears to be a transcript. Please use the transcript import and select the tape. ' \
          'For an edit-table import, use the edit-table template.',
      de: 'Diese Datei scheint ein Transkript zu sein. Bitte verwenden Sie den Transkriptimport und wählen Sie ' \
          'das Band aus. Verwenden Sie für den Import einer Erschließungstabelle die entsprechende Vorlage.'
    })
  end

  # Removes only the guidance introduced by this migration.
  # @return [void]
  def down
    TranslationValue.where(key: %w[
      import_validation.file.edit_table_in_transcript
      import_validation.file.transcript_in_edit_table
    ]).destroy_all
  end
end
