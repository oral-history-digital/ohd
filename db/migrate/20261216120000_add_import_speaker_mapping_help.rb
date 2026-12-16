# frozen_string_literal: true

# Explains temporary speaker mapping in transcript and edit-table import forms.
class AddImportSpeakerMappingHelp < ActiveRecord::Migration[8.1]
  # Stores localized guidance without changing existing speaker designations.
  # @return [void]
  def up
    TranslationValue.create_or_update_for_key('import_validation.speaker_mapping_help', {
      en: 'Please assign a speaker code from the uploaded file to each person (for example: Peter Miller → speaker_00). ' \
          'Select “%{choose}” or leave the field empty to leave that person unmapped. ' \
          'Speaker codes from the uploaded file will not be saved.',
      de: 'Bitte ordnen Sie jeder Person ein Sprecherkürzel aus der hochgeladenen Datei zu (z. B. Peter Miller -> speaker_00). ' \
          'Wählen Sie „%{choose}“ oder lassen Sie das Feld leer, um die Person nicht zuzuordnen. ' \
          'Sprecherkürzel aus der hochgeladenen Datei werden nicht übernommen.'
    })
  end

  # Removes the guidance introduced by this migration.
  # @return [void]
  def down
    TranslationValue.where(key: 'import_validation.speaker_mapping_help').destroy_all
  end
end
