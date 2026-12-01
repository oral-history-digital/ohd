# frozen_string_literal: true

# Adds a temporary import diagnostic for the segment duration storage limit.
class AddFinalSegmentDurationError < ActiveRecord::Migration[8.1]
  # Stores the error shown by pre-checks and background import emails.
  # @return [void]
  def up
    value = TranslationValue.find_or_create_by!(key: 'import_validation.duration.final_segment_too_long')
    # Runtime translations use %{name} interpolation in both Ruby and JavaScript.
    # rubocop:disable Style/FormatStringToken
    {
      en: 'The last segment would have a duration of %{duration}, because the tape ends at %{tape_end}. ' \
          'The current maximum is %{maximum} seconds per segment. ' \
          'Check that the transcript is complete and the stored tape duration is correct.',
      de: 'Das letzte Segment hätte eine Dauer von %{duration}, da das Band bei %{tape_end} endet. ' \
          'Derzeit sind höchstens %{maximum} Sekunden pro Segment möglich. ' \
          'Prüfen Sie, ob das Transkript vollständig und die gespeicherte Banddauer korrekt ist.'
    }.each do |locale, text|
      value.translations.find_or_initialize_by(locale: locale).update!(value: text)
    end
    # rubocop:enable Style/FormatStringToken
  end

  # Removes only the diagnostic introduced by this migration.
  # @return [void]
  def down
    TranslationValue.where(key: 'import_validation.duration.final_segment_too_long').destroy_all
  end
end
