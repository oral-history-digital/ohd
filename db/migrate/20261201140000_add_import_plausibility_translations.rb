# frozen_string_literal: true

# Adds runtime messages for non-blocking transcript completeness warnings.
class AddImportPlausibilityTranslations < ActiveRecord::Migration[8.1]
  # Runtime translations use %{name} interpolation in both Ruby and JavaScript.
  # rubocop:disable Style/FormatStringToken
  TRANSLATIONS = {
    'warnings' => {
      en: 'Please review these warnings before starting the import. You can still continue.',
      de: 'Bitte prüfen Sie diese Hinweise vor dem Import. Sie können trotzdem fortfahren.'
    },
    'plausibility.final_start_gap' => {
      en: 'The last segment starts at %{position}, but the tape ends at %{tape_end} (%{gap} later). ' \
          'Check whether you intended to upload a partial transcript.',
      de: 'Das letzte Segment beginnt bei %{position}, das Band endet jedoch erst bei %{tape_end} ' \
          '(%{gap} später). Prüfen Sie, ob Sie absichtlich ein unvollständiges Transkript hochladen.'
    },
    'plausibility.final_end_gap' => {
      en: 'The last subtitle cue ends at %{position}, but the tape ends at %{tape_end} (%{gap} later). ' \
          'Check whether you intended to upload a partial transcript.',
      de: 'Der letzte Untertitel endet bei %{position}, das Band endet jedoch erst bei %{tape_end} ' \
          '(%{gap} später). Prüfen Sie, ob Sie absichtlich ein unvollständiges Transkript hochladen.'
    },
    'plausibility.replace_tape' => {
      en: '“Delete existing transcript” is enabled. Continuing deletes all existing segments, headings, ' \
          'and keywords for this tape, including those after the uploaded transcript’s final timestamp.',
      de: '„Vorhandenes Transkript löschen“ ist aktiviert. Beim Fortfahren werden alle vorhandenen Segmente, ' \
          'Überschriften und Schlagwörter dieses Bandes gelöscht, ' \
          'auch nach dem letzten Timecode der hochgeladenen Datei.'
    },
    'plausibility.replace_interview' => {
      en: 'This edit-table import replaces all tapes and their existing segments, headings, and keywords ' \
          'for the interview. Content missing from the uploaded file will not be retained.',
      de: 'Dieser Import der Erschließungstabelle ersetzt alle Bänder und deren vorhandene Segmente, ' \
          'Überschriften und Schlagwörter des Interviews. Inhalte, die in der Datei fehlen, bleiben nicht erhalten.'
    }
  }.freeze
  # rubocop:enable Style/FormatStringToken

  # Stores warning descriptions in the supported interface languages.
  # @return [void]
  def up
    TRANSLATIONS.each do |code, translations|
      value = TranslationValue.find_or_create_by!(key: "import_validation.#{code}")
      translations.each do |locale, text|
        value.translations.find_or_initialize_by(locale: locale).update!(value: text)
      end
    end
  end

  # Removes only the warnings introduced by this migration.
  # @return [void]
  def down
    TranslationValue.where(key: TRANSLATIONS.keys.map { |code| "import_validation.#{code}" }).destroy_all
  end
end
