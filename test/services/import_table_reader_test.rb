require 'test_helper'
require 'zip'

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

  test 'identifies edit tables in transcript import before checking row timestamps' do
    ["\t", ';', ','].each do |delimiter|
      [%w[Tape Timecode Speaker] + ['Transcript (rus)'],
       %w[Band Timecode Sprecher] + ['Transkript (ger)'],
       %w[tape timecode speaker] + ['transcript (rus)']].each do |headings|
        content = CSV.generate(**CSV_OPTIONS.merge(col_sep: delimiter)) do |csv|
          csv << headings
          csv << [1, '00:45:00.000', 'INT', 'First tape']
          csv << [2, '00:00:01.000', 'INT', 'Second tape']
        end
        with_csv(content) do |path|
          error = assert_raises(Timecode::ImportFormatError) do
            ImportTableReader.open(path, headers: TranscriptSpreadsheetImport::HEADERS, expected_format: :transcript)
          end
          assert_equal ['file.edit_table_in_transcript'], error.issues.pluck(:code)
        end
      end
    end
  end

  test 'identifies translated edit tables even when transcript headings do not match' do
    {
      tape_number: 'Bobine', timecode: 'Repère', speaker_designation: 'Locuteur',
      transcript: 'Texte (%{original_locale})'
    }.each do |field, label|
      TranslationValue.create_or_update_for_key("edit_column_header.#{field}", fr: label)
    end
    ["\t", ';', ','].each do |delimiter|
      content = CSV.generate(**CSV_OPTIONS.merge(col_sep: delimiter)) do |csv|
        csv << ['Bobine', 'Repère', 'Locuteur', 'Texte (fra)']
      end
      with_csv(content) do |path|
        error = assert_raises(Timecode::ImportFormatError) do
          ImportTableReader.open(path, headers: TranscriptSpreadsheetImport::HEADERS, expected_format: :transcript)
        end
        assert_equal ['file.edit_table_in_transcript'], error.issues.pluck(:code)
      end
    end
  end

  test 'recognizes transcript CSVs in edit-table import without masking incomplete edit tables' do
    headers = { tape: /\ATape\z/, timecode: /\ATimecode\z/, speaker: /\ASpeaker\z/, transcript: /\ATranscript \(rus\)\z/ }
    ["\t", ';', ','].each do |delimiter|
      with_csv([%w[Timecode Speaker Transcript].join(delimiter), ['bad timecode', 'INT', 'Text'].join(delimiter)].join("\n")) do |path|
        error = assert_raises(Timecode::ImportFormatError) do
          ImportTableReader.open(path, headers: headers, expected_format: :edit_table)
        end
        assert_equal ['file.transcript_in_edit_table'], error.issues.pluck(:code)
      end
    end
    with_csv("Tape;Timecode;Speaker;Transcript (rus)\n") do |path|
      sheet = ImportTableReader.open(path, headers: headers, expected_format: :edit_table)
      assert_equal ['Tape', 'Timecode', 'Speaker', 'Transcript (rus)'], sheet.row(1)
    end
    with_csv("Tape;Timecode;Speaker\n") do |path|
      error = assert_raises(Timecode::ImportFormatError) do
        ImportTableReader.open(path, headers: headers, expected_format: :edit_table)
      end
      assert_equal ['file.missing_header'], error.issues.pluck(:code)
    end
  end

  test 'valid transcripts may have extra columns without becoming edit tables' do
    with_csv("Timecode;Speaker;Transcript;Tape;Notes\n00:00:01.000;INT;Text;1;Note\n") do |path|
      sheet = ImportTableReader.open(path, headers: TranscriptSpreadsheetImport::HEADERS, expected_format: :transcript)
      assert_equal 'Text', ImportValidation.parse_table(sheet, headers: TranscriptSpreadsheetImport::HEADERS).sole[:transcript]
    end
  end

  test 'spreadsheet speaker discovery rejects edit-table headers with worksheet context' do
    Tempfile.create(['wrong-import', '.ods']) do |file|
      FileUtils.cp(Rails.root.join('test/files/transcript_de.ods'), file.path)
      Zip::File.open(file.path) do |zip|
        content = zip.read('content.xml').sub('<text:p>TRANSCRIPT</text:p>', '<text:p>Transcript (ger)</text:p>')
        content = content.sub('</table:table-row>',
          '<table:table-cell office:value-type="string"><text:p>Tape</text:p></table:table-cell></table:table-row>')
        zip.get_output_stream('content.xml') { |stream| stream.write(content) }
      end
      error = assert_raises(Timecode::ImportFormatError) do
        ImportSpeakerLabels.new({ file_path: file.path }).call
      end
      assert_equal ['file.edit_table_in_transcript'], error.issues.pluck(:code)
      assert error.issues.sole[:location][:sheet].present?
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
