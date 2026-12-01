require 'test_helper'

class ImportValidationMessagesTest < ActiveSupport::TestCase
  setup do
    {
      'test.message' => { en: 'Check the timestamp.', de: 'Zeitstempel prüfen.' },
      'test.frames' => { en: 'Frame limit: %{max} at %{rate} fps.' },
      'location.row' => { en: 'Row %{value}', de: 'Zeile %{value}' },
      'field.timecode' => { en: 'Timecode', de: 'Zeitstempel' },
      'empty_value' => { en: '(empty)' },
      'value_message' => { en: '%{field} %{value}. %{message}', de: '%{field} %{value}. %{message}' },
      'located_message' => { en: '%{location}: %{message}', de: '%{location}: %{message}' }
    }.each do |code, translations|
      TranslationValue.create_or_update_for_key("import_validation.#{code}", translations)
    end
  end

  test 'renders codes and source locations in the recipient language without changing issues' do
    issues = [ImportValidation.issue(
      'test.message',
      params: { value: '00:61:00.000' },
      location: { row: 4, field: 'timecode' }
    )]
    original = issues.deep_dup

    assert_equal 'Row 4: Timecode "00:61:00.000". Check the timestamp.',
                 ImportValidationMessages.render(issues, :en)
    assert_equal 'Zeile 4: Zeitstempel "00:61:00.000". Zeitstempel prüfen.',
                 ImportValidationMessages.render(issues, :de)
    assert_equal ImportValidationMessages.render(issues, :en), ImportValidationMessages.render(issues, :fr)
    assert_equal original, issues
    assert_equal issues, JSON.parse(issues.to_json, symbolize_names: true)
  end

  test 'renders empty values and interpolates frame limits' do
    issues = [
      ImportValidation.issue('test.message', params: { value: nil }, location: { row: 2 }),
      ImportValidation.issue('test.frames', params: { rate: 24, max: 23 })
    ]

    message = ImportValidationMessages.render(issues, :en)
    assert_includes message, 'Row 2: Timecode (empty). Check the timestamp.'
    assert_includes message, "\nFrame limit: 23 at 24 fps."
  end

  test 'renders missing header diagnostics in English and German' do
    require Rails.root.join('db/migrate/20261201120000_add_import_header_validation_translations').to_s
    AddImportHeaderValidationTranslations.new.up
    issue = ImportValidation.issue('file.missing_header', params: { column: 'Speaker / Sprecher' })

    assert_includes ImportValidationMessages.render([issue], :en), 'Required column heading missing: Speaker / Sprecher.'
    assert_includes ImportValidationMessages.render([issue], :de), 'Erforderliche Spaltenüberschrift fehlt: Speaker / Sprecher.'
  end

  test 'renders plausibility warnings with time values in English and German' do
    require Rails.root.join('db/migrate/20261201140000_add_import_plausibility_translations').to_s
    AddImportPlausibilityTranslations.new.up
    warning = ImportValidation.issue('plausibility.final_start_gap', params: {
      position: '00:05:00.000', tape_end: '01:00:00.000', gap: '00:55:00.000'
    })
    %i[en de].each do |locale|
      message = ImportValidationMessages.render([warning], locale)
      %w[00:05:00.000 01:00:00.000 00:55:00.000].each { |value| assert_includes message, value }
      refute_includes message, '%{'
    end
  end

  test 'renders the final duration limit in English and German' do
    require Rails.root.join('db/migrate/20261201150000_add_final_segment_duration_error').to_s
    AddFinalSegmentDurationError.new.up
    issue = ImportValidation.issue('duration.final_segment_too_long', params: {
      duration: '00:55:00.000', tape_end: '01:00:00.000', maximum: 999.99
    })
    %i[en de].each do |locale|
      message = ImportValidationMessages.render([issue], locale)
      %w[00:55:00.000 01:00:00.000 999.99].each { |value| assert_includes message, value }
      refute_includes message, '%{'
    end
  end

  test 'renders speaker-independent duplicate counts for uploads and existing transcripts' do
    require Rails.root.join('db/migrate/20261125120000_add_import_validation_translations').to_s
    %w[segment.ambiguous segment.duplicate_existing].each do |code|
      texts = AddImportValidationTranslations::TRANSLATIONS.fetch(code)
      TranslationValue.create_or_update_for_key("import_validation.#{code}", %i[en de].zip(texts).to_h)
      issue = ImportValidation.issue(
        code, params: { value: '00:19:31.040', timecode: '00:19:31.040', count: 3 }, location: { row: 67 }
      )
      %i[en de].zip(texts).each do |locale, text|
        expected = text.gsub('%{count}', '3').gsub('%{timecode}', '00:19:31.040')
        assert_includes ImportValidationMessages.render([issue], locale), expected
      end
    end
  end
end
