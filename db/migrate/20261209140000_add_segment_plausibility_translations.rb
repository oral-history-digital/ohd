# frozen_string_literal: true

# Adds long-segment warnings and known-tape-boundary errors for transcript imports.
class AddSegmentPlausibilityTranslations < ActiveRecord::Migration[8.1]
  # rubocop:disable Style/FormatStringToken -- Runtime translations share %{name} interpolation with JavaScript.
  TRANSLATIONS = {
    'plausibility.long_segment_gap' => {
      en: 'There are %{duration} between this segment at %{position} and the next segment at %{end_position}. ' \
          'Check whether transcript rows are missing or a timestamp is incorrect.',
      de: 'Zwischen diesem Segment bei %{position} und dem nächsten bei %{end_position} liegen %{duration}. ' \
          'Prüfen Sie, ob Transkriptzeilen fehlen oder ein Timecode falsch ist.'
    },
    'plausibility.long_subtitle' => {
      en: 'This subtitle lasts %{duration}, from %{position} to %{end_position}. ' \
          'Check its start and end timestamps.',
      de: 'Dieser Untertitel dauert %{duration}, von %{position} bis %{end_position}. ' \
          'Prüfen Sie Start- und End-Timecode.'
    },
    'plausibility.long_final_segment' => {
      en: 'The last segment starts at %{position}. Its inferred duration is %{duration}, ' \
          'based on the stored tape end at %{end_position}. ' \
          'Check that the transcript is complete and the stored tape duration is correct.',
      de: 'Das letzte Segment beginnt bei %{position}. Aus dem gespeicherten Bandende bei %{end_position} ' \
          'ergibt sich eine berechnete Dauer von %{duration}. ' \
          'Prüfen Sie die Vollständigkeit des Transkripts und die Banddauer.'
    },
    'timecode.after_tape_end' => {
      en: 'The segment starts at %{position}, beyond the stored tape end at %{tape_end}. ' \
          'The tolerance for rounding is %{tolerance} second. Check the timestamp and stored tape duration.',
      de: 'Das Segment beginnt bei %{position}, nach dem gespeicherten Bandende bei %{tape_end}. ' \
          'Die Rundungstoleranz beträgt %{tolerance} Sekunde. Prüfen Sie Timecode und gespeicherte Banddauer.'
    },
    'duration.end_after_tape_end' => {
      en: 'The segment ends at %{position}, beyond the stored tape end at %{tape_end}. ' \
          'The tolerance for rounding is %{tolerance} second. Check the timestamps and stored tape duration.',
      de: 'Das Segment endet bei %{position}, nach dem gespeicherten Bandende bei %{tape_end}. ' \
          'Die Rundungstoleranz beträgt %{tolerance} Sekunde. Prüfen Sie die Timecodes und gespeicherte Banddauer.'
    }
  }.freeze
  PREVIOUS_FINAL_START_GAP = {
    en: 'The last segment starts at %{position}, but the tape ends at %{tape_end} (%{gap} later). ' \
        'Check whether you intended to upload a partial transcript.',
    de: 'Das letzte Segment beginnt bei %{position}, das Band endet jedoch erst bei %{tape_end} ' \
        '(%{gap} später). Prüfen Sie, ob Sie absichtlich ein unvollständiges Transkript hochladen.'
  }.freeze
  # rubocop:enable Style/FormatStringToken

  # Stores localized warnings and errors and removes the obsolete final-start-gap warning.
  # @return [void]
  def up
    TranslationValue.where(key: 'import_validation.plausibility.final_start_gap').destroy_all
    TRANSLATIONS.each do |code, translations|
      TranslationValue.create_or_update_for_key("import_validation.#{code}", translations)
    end
  end

  # Removes new diagnostics and restores the previous final-gap wording.
  # @return [void]
  def down
    keys = TRANSLATIONS.keys
    TranslationValue.where(key: keys.map { |code| "import_validation.#{code}" }).destroy_all
    TranslationValue.create_or_update_for_key(
      'import_validation.plausibility.final_start_gap', PREVIOUS_FINAL_START_GAP
    )
  end
end
