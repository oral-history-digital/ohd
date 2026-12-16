# frozen_string_literal: true

# Reads speaker designations without validating timing or changing interview data.
class ImportSpeakerLabels
  # @param options [Hash] Authorized interview, temporary upload path, and header locale
  # @param edit_table [Boolean] Whether to use the edit-table CSV headers and reader
  def initialize(options, edit_table: false)
    @options = options
    @edit_table = edit_table
  end

  # Extracts unique, nonblank labels while preserving the values used by the importer.
  # @return [Array<String>] Speaker labels, or no labels for unstructured formats
  # @raise [Timecode::ImportFormatError, CSV::MalformedCSVError] If the table is unreadable or targets the other importer
  def call
    path = @options.fetch(:file_path).to_s
    labels = if @edit_table
               EditTableImport.new(@options[:interview], path, @options[:locale]).sheet.pluck(:speaker_designation)
             elsif TranscriptSpreadsheetImport::EXTENSIONS.include?(File.extname(path).delete_prefix('.'))
               workbook = ImportTableReader.open(
                 path, headers: TranscriptSpreadsheetImport::HEADERS, labels: TranscriptSpreadsheetImport::HEADER_LABELS,
                       expected_format: :transcript
               )
               workbook.sheets.flat_map do |name|
                 ImportValidation.parse_table(
                   workbook.sheet(name),
                   headers: TranscriptSpreadsheetImport::HEADERS.slice(:speaker),
                   labels: TranscriptSpreadsheetImport::HEADER_LABELS.slice(:speaker),
                   location: workbook.is_a?(Roo::CSV) ? {} : { sheet: name }
                 ).pluck(:speaker)
               end
             elsif File.extname(path) == '.vtt'
               TranscriptSubtitleReader.new(path).speaker_designations
             else
               []
             end
    labels.compact.map(&:to_s).reject(&:blank?).uniq
  end
end
