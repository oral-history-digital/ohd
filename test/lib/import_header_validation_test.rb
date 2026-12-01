require 'test_helper'

class ImportHeaderValidationTest < ActiveSupport::TestCase
  test 'reports only missing columns using readable names rather than patterns' do
    with_sheet("Timecode\tSpeaker\tWrong\n00:00:01.000\tINT\tText\n") do |sheet|
      error = assert_raises(Timecode::ImportFormatError) do
        ImportValidation.parse_table(
          sheet, headers: TranscriptSpreadsheetImport::HEADERS,
          labels: TranscriptSpreadsheetImport::HEADER_LABELS, location: { sheet: 'Transcript' }
        )
      end
      assert_equal [ImportValidation.issue(
        'file.missing_header',
        params: { column: TranscriptSpreadsheetImport::HEADER_LABELS[:transcript] },
        location: { sheet: 'Transcript' }
      )], error.issues
    end
  end

  test 'retains aliases reordered columns extra columns and header search after a preamble' do
    with_sheet("Transcript export\nIgnored\tSprecher\tTranslation\tIn\nExtra\tINT\tText\t00:00:01.000\n") do |sheet|
      rows = ImportValidation.parse_table(sheet, headers: TranscriptSpreadsheetImport::HEADERS)
      assert_equal [{ speaker: 'INT', transcript: 'Text', timecode: '00:00:01.000' }], rows
    end
  end

  test 'empty tables report every required heading' do
    with_sheet('') do |sheet|
      error = assert_raises(Timecode::ImportFormatError) do
        ImportValidation.parse_table(sheet, headers: { timecode: 'Timecode', speaker: 'Speaker' })
      end
      assert_equal ['Timecode', 'Speaker'], error.issues.map { |issue| issue[:params][:column] }
    end
  end

  private

  # Opens a temporary CSV using the same options as transcript imports.
  # @param content [String] CSV content
  # @yieldparam sheet [Roo::CSV] Worksheet under test
  # @return [void]
  def with_sheet(content)
    Tempfile.create(['import-headers', '.csv']) do |file|
      file.write(content)
      file.flush
      yield Roo::Spreadsheet.open(file.path, csv_options: CSV_OPTIONS)
    end
  end
end
