require "test_helper"
require 'minitest/mock'
require 'stringio'

class Interview::ExportTest < ActiveSupport::TestCase
  def setup
    @project = DataHelper.project_with_contribution_types_and_metadata_fields
    @interview = DataHelper.interview_with_everything(@project, 1)
  end

  def interview
    @interview
  end

  test 'exporting to vtt should write the original transcript of tape 1' do
    @vtt = interview.to_vtt(:rus, 1)
    assert_equal("WEBVTT\n\n1\n00:00:02.000 --> 00:00:09.000\nИтак, сегодня 10-ое сентября 2005-го года, и мы находимся в гостях у Константина Войтовича Адамца\n", @vtt)
  end

  test 'exporting to vtt should write the original transcript of tape 2' do
    @vtt = interview.to_vtt(:rus, 2)
    assert_equal("WEBVTT\n\n1\n00:02:02.000 --> 00:02:09.000\nИ, я бы попросил Вас, Константин Войтович, расскажите, пожалуйста, историю Вашей жизни\n", @vtt)
  end

  test 'exporting to vtt should write the translation of tape 1' do
    @vtt = interview.to_vtt(:ger, 1)
    assert_equal("WEBVTT\n\n1\n00:00:02.000 --> 00:00:09.000\nAlso gut, heute ist der 10. September 2005, und wir sind bei Konstantin Woitowitsch Adamez\n", @vtt)
  end

  test 'exporting to csv should write the header correctly' do
    @csv = interview.to_csv(:rus, 1)
    @rows = @csv.split(/\n/)
    @header_row_entries = @rows[0].split(/\t/)

    assert_equal("Timecode", @header_row_entries[0])
    assert_equal("Speaker", @header_row_entries[1])
    assert_equal("Transkript", @header_row_entries[2])
  end

  test 'exporting to csv should write the original transcript of tape 1' do
    @csv = interview.to_csv(:rus, 1)
    @rows = @csv.split(/\n/)
    @first_row_entries = @rows[1].split(/\t/)

    assert_equal("00:00:02.000", @first_row_entries[0])
    assert_equal("INT", @first_row_entries[1])
    assert_equal("Итак, сегодня 10-ое сентября 2005-го года, и мы находимся в гостях у Константина Войтовича Адамца", @first_row_entries[2])
  end

  test 'exporting to csv should write the original transcript of tape 2' do
    @csv = interview.to_csv(:rus, 2)
    @rows = @csv.split(/\n/)
    @first_row_entries = @rows[1].split(/\t/)

    assert_equal("00:02:02.000", @first_row_entries[0])
    assert_equal("AB", @first_row_entries[1])
    assert_equal("И, я бы попросил Вас, Константин Войтович, расскажите, пожалуйста, историю Вашей жизни", @first_row_entries[2])
  end

  test 'exporting to csv should write the translation of tape 1' do
    @csv = interview.to_csv(:ger, 1)
    @rows = @csv.split(/\n/)
    @first_row_entries = @rows[1].split(/\t/)

    assert_equal("00:00:02.000", @first_row_entries[0])
    assert_equal("INT", @first_row_entries[1])
    assert_equal("Also gut, heute ist der 10. September 2005, und wir sind bei Konstantin Woitowitsch Adamez", @first_row_entries[2])
  end

  test 'export photos csv should write the header correctly' do
    @csv = interview.photos_csv(:ru, false)
    @rows = @csv.split(/\n/)
    @header_row_entries = @rows[0].split(/\t/)

    assert_equal('Interview-ID', @header_row_entries[0])
    assert_equal('Bild-ID', @header_row_entries[1])
    assert_equal('Dateiname', @header_row_entries[2])
    assert_equal('Beschreibung', @header_row_entries[3])
    assert_equal('Datum', @header_row_entries[4])
    assert_equal('Ort', @header_row_entries[5])
    assert_equal('Fotograf*in/Urheber*in', @header_row_entries[6])
    assert_equal('Quelle/Lizenz', @header_row_entries[7])
    assert_equal('Format', @header_row_entries[8])
    assert_equal('Öffentlich', @header_row_entries[9])
  end

  test 'export photos csv should write correct csv' do
    photo = interview.photos.first
    @csv = interview.photos_csv(:de, false)
    @rows = @csv.split(/\n/)
    @first_row_entries = @rows[1].split(/\t/)

    assert_equal(interview.archive_id, @first_row_entries[0])
    assert_equal(photo.public_id, @first_row_entries[1])
    assert_equal(photo.photo_file_name, @first_row_entries[2])
    assert_equal(photo.caption(:de), @first_row_entries[3])
    assert_equal(photo.date(:de), @first_row_entries[4])
    assert_equal(photo.place(:de), @first_row_entries[5])
    assert_equal(photo.photographer(:de), @first_row_entries[6])
    assert_equal(photo.license(:de), @first_row_entries[7])
    assert_equal(photo.photo_content_type, @first_row_entries[8])
    assert_equal(@first_row_entries[9], 'ja')
  end

  test 'should export transcript PDF correctly' do
    pdf = interview.to_pdf(:ru, 'ger')
    # analyze returns strings without whitespace
    #pdf_analysis = PDF::Inspector::Text.analyze(pdf)
    #expect(pdf_analysis.strings.include?("Also gut, heute ist der 10. September 2005, und wir sind bei Konstantin Woitowitsch Adamez".gsub(/\s+/, ""))).to be_truthy
    reader = PDF::Reader.new(StringIO.new(pdf))
    assert_match(/Перевод интервью Константин Адамец/, reader.pages[0].text)
    assert_match(/Also gut, heute ist der 10. September 2005, und wir sind bei/, reader.pages[3].text)
    assert_match(/Und ich würde Sie bitten, Konstantin Woitowitsch, erzählen Sie\s+bitte/, reader.pages[3].text)
  end

  test 'should render rtl speaker labels before the segment text' do
    segment = interview.segments.first
    segment.translations.create!(locale: 'heb-public', text: 'שלום')

    latex = LatexToPdf.stub(:generate_pdf, ->(code, _config) { code }) do
      interview.to_pdf(:de, 'heb')
    end

    assert_match(/\\speakerlabeltopright\{[^{}]+\}\\texthebrew\{שלום\}/, latex)
  end

  test 'should wrap arabic transcript segment in one rtl run' do
    segment = interview.segments.first
    segment.translations.create!(locale: 'ara-public', text: 'مرحبا، كيف حالك؟ كِتاب')

    latex = LatexToPdf.stub(:generate_pdf, ->(code, _config) { code }) do
      interview.to_pdf(:de, 'ara')
    end

    assert_match(/\\textarabic\{مرحبا، كيف حالك؟ كِتاب\}/, latex)
  end

  test 'should wrap hebrew transcript segment in one rtl run' do
    segment = interview.segments.first
    segment.translations.create!(locale: 'heb-public', text: 'שלום, עולם! מה שלומך?')

    latex = LatexToPdf.stub(:generate_pdf, ->(code, _config) { code }) do
      interview.to_pdf(:de, 'heb')
    end

    assert_match(/\\texthebrew\{שלום, עולם! מה שלומך\?\}/, latex)
  end

  test 'should not use the rtl speaker label for ltr transcripts' do
    latex = LatexToPdf.stub(:generate_pdf, ->(code, _config) { code }) do
      interview.to_pdf(:ru, 'ger')
    end

    assert_no_match(/speakerlabeltopright/, latex)
    assert_match(/\\textit\{[^{}]+: \}/, latex)
  end

  test 'should include notes on transcript PDF first page when enabled' do
    locale = 'ru'
    interview.update!(include_notes_in_transcript_pdf: true)
    translation = interview.translations.find_or_initialize_by(locale: locale)
    translation.update!(notes: 'Notes for transcript PDF test')

    pdf = interview.to_pdf(:ru, 'ger')
    reader = PDF::Reader.new(StringIO.new(pdf))

    assert_match(/Notes for transcript PDF test/, reader.pages[0].text)
  end

  test 'should not include notes on transcript PDF first page when disabled' do
    locale = 'ru'
    interview.update!(include_notes_in_transcript_pdf: false)
    translation = interview.translations.find_or_initialize_by(locale: locale)
    translation.update!(notes: 'Hidden notes for transcript PDF test')

    pdf = interview.to_pdf(:ru, 'ger')
    reader = PDF::Reader.new(StringIO.new(pdf))

    refute_match(/Hidden notes for transcript PDF test/, reader.pages[0].text)
  end

  test 'should use ui locale notes for transcript pdf' do
    interview.update!(include_notes_in_transcript_pdf: true)
    interview.translations.find_or_initialize_by(locale: 'de').update!(notes: 'Deutsche Notiz')
    interview.translations.find_or_initialize_by(locale: 'ru').update!(notes: 'Russian note')

    pdf = interview.to_pdf(:ru, 'ger')
    reader = PDF::Reader.new(StringIO.new(pdf))

    assert_match(/Russian note/, reader.pages[0].text)
    refute_match(/Deutsche Notiz/, reader.pages[0].text)
  end

  test 'should use ui locale metadata labels when exporting german transcript with english ui locale' do
    interview.update!(include_notes_in_transcript_pdf: true)
    interview.translations.find_or_initialize_by(locale: 'de').update!(notes: 'Deutsche Notiz')

    pdf = interview.to_pdf(:en, 'ger')
    reader = PDF::Reader.new(StringIO.new(pdf))
    first_page = reader.pages[0].text

    # Read labels from TranslationValue to keep this test stable if wording changes.
    en_date_label = TranslationValue.for('activerecord.attributes.interview.interview_date', 'en')
    de_date_label = TranslationValue.for('activerecord.attributes.interview.interview_date', 'de')
    en_notes_label = TranslationValue.for('metadata_labels.notes', 'en', {}, true)
    de_notes_label = TranslationValue.for('metadata_labels.notes', 'de', {}, true)

    assert_match(/#{Regexp.escape(en_date_label)}:/, first_page)
    refute_match(/#{Regexp.escape(de_date_label)}:/, first_page)

    # Notes rendering depends on test data: if the English notes label is present,
    # it must have content. In all cases, the German label must not appear.
    if first_page.match?(/#{Regexp.escape(en_notes_label)}:/)
      assert_match(/#{Regexp.escape(en_notes_label)}:\s+\S+/, first_page)
    end
    refute_match(/#{Regexp.escape(de_notes_label)}:/, first_page) if de_notes_label != en_notes_label
    refute_match(/missing translation-value:/, first_page)
  end

  test 'content locale label falls back to ISO language name when translation is missing' do
    label = interview.send(
      :content_locale_human_label_for_pdf,
      content_label_locale: 'ta',
      header_locale: 'de',
      content_locale: 'tam',
    )

    assert_equal('Tamil', label)
  end

  test 'should export biography PDF correctly' do
    pdf = interview.biography_pdf(:de, :de)
    #pdf_analysis = PDF::Inspector::Text.analyze(pdf)
    #expect(pdf_analysis.strings.include?("15.09.1925: Geburt im Dorf Stasi, Bez. Dikanka, Gebiet Poltawa. Konstantin Wojtowitsch hat vier Geschwister".gsub(/\s+/, ""))).to be_truthy
    reader = PDF::Reader.new(StringIO.new(pdf))
    assert_match(/Kurzbiografie: Konstantin Adamez/, reader.pages[0].text)
    assert_match(/15.09.1925: Geburt im Dorf Stasi, Bez. Dikanka, Gebiet /, reader.pages[0].text)
  end

  test 'should export observations PDF correctly' do
    pdf = interview.observations_pdf(:ru, :de)
    #pdf_analysis = PDF::Inspector::Text.analyze(pdf)
    #expect(pdf_analysis.strings.include?('1\nInternational Slave- und Forced Labourers Documentation Project – Internationales Sklaven- und Zwangsarbeiter Befragungsprojekt\nInterview mit Adamez Konstantin Wojtowitsch\nProtokoll\nAudiointerview am 10. September 2005 in Minsk \t\n(Weißrussland/Belarus)\nAdresse: Wohnung von Adamez Konstantin Wojtowitsch'.gsub(/\s+/, ""))).to be_truthy
    reader = PDF::Reader.new(StringIO.new(pdf))
    assert_match(/Protokoll \(deutsch\) des Interviews mit Константин Адамец/, reader.pages[0].text)
    assert_match(/International Slave- und Forced Labourers Documentation Project/, reader.pages[0].text)
  end

end

