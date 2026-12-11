require 'test_helper'

# Verifies header-based delimiter selection using real CSV files and Roo parsing.
class ImportTableReaderTest < ActiveSupport::TestCase
  test 'supports tabs semicolons and commas without splitting quoted transcript text' do
    text = "Comma, semicolon; tab\t and \"quotes\"\nsecond line"
    ["\t", ';', ','].each do |delimiter|
      content = CSV.generate(**CSV_OPTIONS.merge(col_sep: delimiter)) do |csv|
        csv << %w[Timecode Speaker Transcript]
        csv << ['00:00:01.000', 'INT', text]
      end
      with_csv(content) do |path|
        sheet = ImportTableReader.open(path, headers: TranscriptSpreadsheetImport::HEADERS)
        row = ImportValidation.parse_table(sheet, headers: TranscriptSpreadsheetImport::HEADERS).sole
        assert_equal text, row[:transcript]
        assert_equal '00:00:01.000', row[:timecode]
        assert_equal 'INT', row[:speaker]
      end
    end
  end

  test 'keeps a valid default ahead of alternative header rows' do
    with_csv("Timecode\tSpeaker\tTranscript\nTimecode;Speaker;Transcript\nTimecode,Speaker,Transcript\n") do |path|
      sheet = ImportTableReader.open(path, headers: TranscriptSpreadsheetImport::HEADERS)
      assert_equal %w[Timecode Speaker Transcript], sheet.row(1)
    end
  end

  test 'retains the edit table semicolon preference when fallback headers also match commas' do
    with_csv("Timecode;Speaker;Transcript\nTimecode,Speaker,Transcript\n") do |path|
      sheet = ImportTableReader.open(
        path, headers: TranscriptSpreadsheetImport::HEADERS, preferred_delimiters: ["\t", ';']
      )
      assert_equal %w[Timecode Speaker Transcript], sheet.row(1)
    end
  end

  test 'rejects ambiguous fallback delimiters instead of guessing' do
    with_csv("Timecode;Speaker;Transcript\nTimecode,Speaker,Transcript\n") do |path|
      error = assert_raises(Timecode::ImportFormatError) do
        ImportTableReader.open(path, headers: TranscriptSpreadsheetImport::HEADERS)
      end
      assert_equal ['file.csv_ambiguous_delimiter'], error.issues.pluck(:code)
    end
  end

  test 'a single header cell matching several patterns cannot select the wrong delimiter' do
    with_csv("Timecode,Translation,Sprecher\n00:00:01.000,Text,INT\n") do |path|
      sheet = ImportTableReader.open(path, headers: TranscriptSpreadsheetImport::HEADERS)
      assert_equal ['Timecode', 'Translation', 'Sprecher'], sheet.row(1)
    end
  end

  test 'preserves missing column details for a recognized delimiter' do
    with_csv("Timecode,Speaker,Wrong\n00:00:01.000,INT,Text\n") do |path|
      error = assert_raises(Timecode::ImportFormatError) do
        ImportTableReader.open(
          path, headers: TranscriptSpreadsheetImport::HEADERS, labels: TranscriptSpreadsheetImport::HEADER_LABELS
        )
      end
      assert_equal ['file.missing_header'], error.issues.pluck(:code)
      assert_equal TranscriptSpreadsheetImport::HEADER_LABELS[:transcript], error.issues.sole[:params][:column]
    end
  end

  test 'unsupported delimiters include delimiter guidance' do
    with_csv("Timecode|Speaker|Transcript\n00:00:01.000|INT|Text\n") do |path|
      error = assert_raises(Timecode::ImportFormatError) do
        ImportTableReader.open(
          path, headers: TranscriptSpreadsheetImport::HEADERS, labels: TranscriptSpreadsheetImport::HEADER_LABELS
        )
      end
      assert_equal 'file.csv_delimiter', error.issues.first[:code]
      assert_includes error.issues.pluck(:code), 'file.missing_header'
    end
  end

  test 'rejects header-only delimiter changes and mixed header delimiters with clear locations' do
    [
      ["Timecode;Speaker;Transkript\n00:00:16.000\tINT_AVP\tSome text\n", 2],
      ["Timecode,Speaker,Transkript\n00:00:16.000\tINT_AVP\tSome text\n", 2],
      ["Timecode,Speaker\tTranskript\n00:00:16.000\tINT_AVP\tSome text\n", 1],
      ["Timecode\tSpeaker\tTranskript\n00:00:16.000;INT_AVP;Some text\n", 2]
    ].each do |content, line|
      with_csv(content) do |path|
        error = assert_raises(Timecode::ImportFormatError) do
          ImportTableReader.open(path, headers: TranscriptSpreadsheetImport::HEADERS)
        end
        assert_equal ['file.csv_inconsistent_delimiter'], error.issues.pluck(:code)
        assert_equal({ row: line }, error.issues.sole[:location])
      end
    end
  end

  test 'missing trailing fields and quoted separators do not imply mixed delimiters' do
    with_csv("Timecode;Speaker;Transkript\n00:00:16.000;INT\n00:00:17.000;INT;\"Text, with\t separators\"\n") do |path|
      sheet = ImportTableReader.open(path, headers: TranscriptSpreadsheetImport::HEADERS)
      rows = ImportValidation.parse_table(sheet, headers: TranscriptSpreadsheetImport::HEADERS)
      assert_equal 2, rows.size
      assert_equal "Text, with\t separators", rows.last[:transcript]
    end
  end

  test 'quoted transcript timestamps are safe with reordered columns and omitted optional fields' do
    content = CSV.generate(**CSV_OPTIONS.merge(col_sep: ';')) do |csv|
      csv << %w[Transcript Speaker Timecode Extra]
      csv << ['Mention,00:00:16.000', nil, '00:00:17.000']
    end
    with_csv(content) do |path|
      sheet = ImportTableReader.open(path, headers: TranscriptSpreadsheetImport::HEADERS)
      row = ImportValidation.parse_table(sheet, headers: TranscriptSpreadsheetImport::HEADERS).sole
      assert_equal 'Mention,00:00:16.000', row[:transcript]
    end
  end

  private

  # Writes CSV content to an upload-like temporary path.
  # @param content [String] Source CSV text
  # @yieldparam path [String] Temporary file path
  # @return [void]
  def with_csv(content)
    Tempfile.create(['delimiter-test', '.csv']) do |file|
      file.write(content)
      file.flush
      yield file.path
    end
  end
end
