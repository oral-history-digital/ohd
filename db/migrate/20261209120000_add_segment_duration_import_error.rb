# frozen_string_literal: true

# Adds a shared import error for segment durations exceeding the current storage limit.
class AddSegmentDurationImportError < ActiveRecord::Migration[8.1]
  # Stores the error used by pre-checks and background imports for spreadsheet rows and subtitle cues.
  # @return [void]
  def up
    value = TranslationValue.find_or_create_by!(key: 'import_validation.duration.segment_too_long')
    # Runtime translations use %{name} interpolation in both Ruby and JavaScript.
    # rubocop:disable Style/FormatStringToken
    {
      en: 'This segment would have a duration of %{duration}. ' \
          'The current maximum is %{maximum} seconds per segment. ' \
          'Check the start and end timestamps or the start timestamp of the following segment.',
      de: 'Dieses Segment hätte eine Dauer von %{duration}. ' \
          'Derzeit sind höchstens %{maximum} Sekunden pro Segment möglich. ' \
          'Prüfen Sie Start- und End-Timecode beziehungsweise den Start-Timecode des folgenden Segments.'
    }.each do |locale, text|
      value.translations.find_or_initialize_by(locale: locale).update!(value: text)
    end
    # rubocop:enable Style/FormatStringToken
  end

  # Removes only the shared duration error introduced here.
  # @return [void]
  def down
    TranslationValue.where(key: 'import_validation.duration.segment_too_long').destroy_all
  end
end
