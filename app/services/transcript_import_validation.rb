# frozen_string_literal: true

# Selects the existing read-only validator using the queued import's file and settings.
class TranscriptImportValidation
  # @param options [Hash] Authorized interview, tape ID, path, locale, and import settings
  def initialize(options)
    @options = options
  end

  # Checks timestamps and segment targets without saving records or queuing jobs.
  # @return [Array<Hash>] Non-blocking plausibility warnings
  # @raise [Timecode::ImportFormatError] If the format, timing, or targets are invalid
  def validate!
    tape = @options[:interview].tapes.find(@options[:tape_id])
    boolean = ActiveModel::Type::Boolean.new
    settings = @options.merge(
      delete_existing: boolean.cast(@options[:delete_existing]),
      update_only_speakers: boolean.cast(@options[:update_only_speakers])
    )
    extension = File.extname(@options[:file_path]).downcase.delete_prefix('.')
    if extension == 'odt'
      TranscriptOdtImport.new(tape, @options[:locale], settings).validate!
      return []
    end

    rows = validated_rows(tape, settings, extension)
    ImportPlausibilityWarnings.for_tape(
      tape, rows,
      subtitles: TranscriptSubtitleReader::EXTENSIONS.include?(extension),
      replacement: settings[:delete_existing] ? :tape : nil
    )
  end

  private

  # Reads source timing and checks segment targets before evaluating completeness.
  # @param tape [Tape] Scoped destination tape
  # @param settings [Hash] Import options with normalized booleans
  # @param extension [String] Lowercase file extension without a dot
  # @return [Array<Hash>] Validated transcript or subtitle rows
  # @raise [Timecode::ImportFormatError] If timing, targets, or the file format are invalid
  def validated_rows(tape, settings, extension)
    path = @options[:file_path]
    case extension
    when *TranscriptSpreadsheetImport::EXTENSIONS
      rate = @options[:frame_rate].presence
      rate = rate.to_i if rate.is_a?(String) && /\A[0-9]+\z/.match?(rate)
      TranscriptSpreadsheetImport.new(tape, @options[:locale], settings.merge(frame_rate: rate)).validate!(path)
    when *TranscriptSubtitleReader::EXTENSIONS
      rows = TranscriptSubtitleReader.new(path).call
      # Subtitle jobs always save cue durations; speaker-only mode applies to spreadsheets.
      TranscriptSegmentImport.new(tape, @options[:locale], settings.except(:update_only_speakers)).validate!(rows)
    else
      raise Timecode::ImportFormatError, ImportValidation.issue('file.unsupported_format')
    end
  end
end
