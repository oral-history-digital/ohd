require 'test_helper'
require 'minitest/mock'

class EditTableTimecodeImportTest < ActiveSupport::TestCase
  setup do
    @project = DataHelper.project_with_contribution_types_and_metadata_fields
    @interview = DataHelper.interview_with_everything(@project, 1, true)
  end

  test 'transcript pre-check and actual import reject an exported edit table without replacing segments' do
    tape = @interview.tapes.first
    original = @interview.segments.pluck(:id, :timecode)
    [:de, :en, :ru].each do |locale|
      ["\t", ';', ','].each do |delimiter|
        with_table(['00:45:00.000', '00:00:01.000'], tape_numbers: [1, 2], header_locale: locale, delimiter: delimiter) do |path|
          importer = TranscriptSpreadsheetImport.new(tape, @interview.alpha3, delete_existing: true)
          [:validate!, :call].each do |method|
            error = assert_raises(Timecode::ImportFormatError) { importer.public_send(method, path) }
            assert_equal ['file.edit_table_in_transcript'], error.issues.pluck(:code)
          end
          assert_equal original, @interview.segments.pluck(:id, :timecode)
        end
      end
    end
  end

  test 'validation preserves tapes and uses proposed speaker designations without saving' do
    original = @interview.tapes.pluck(:id)
    contribution = @interview.contributions.first
    designation = contribution.speaker_designation
    with_table(['00:00:01.000']) do |path|
      importer = EditTableImport.new(@interview, path, :de, false,
        contributions_attributes: { '0' => { id: contribution.id, speaker_designation: 'PROPOSED' } })
      rows = importer.validate!
      assert_equal '00:00:01.000', rows.first[:timecode]
      assert_equal 'PROPOSED', importer.contributions[contribution.person_id]
    end
    assert_equal original, @interview.tapes.pluck(:id)
    assert_equal designation, contribution.reload.speaker_designation
  end

  test 'edit-table import maps upload labels without changing saved designations' do
    contribution = @interview.contributions.first
    contribution.update!(speaker_designation: 'FT')
    with_table(['00:00:01.000'], speakers: ['speaker_00']) do |path|
      EditTableImport.new(@interview, path, :de, false,
        contributions_attributes: { '0' => { id: contribution.id, speaker_designation: 'speaker_00' } }).process
    end
    assert_equal contribution.person_id, @interview.segments.reload.sole.speaker_id
    assert_equal 'FT', contribution.reload.speaker_designation
  end

  test 'edit-table import leaves ambiguous speaker labels unassigned' do
    @interview.contributions.each { |contribution| contribution.update!(speaker_designation: 'FT') }
    with_table(['00:00:01.000'], speakers: ['FT']) do |path|
      EditTableImport.new(@interview, path, :de).process
    end
    assert_nil @interview.segments.reload.sole.speaker_id
  end

  test 'edit-table import respects explicitly blank mappings despite matching initials' do
    contribution = @interview.contributions.first
    contribution.update!(speaker_designation: nil)
    initials = contribution.person.initials
    assert initials.present?
    with_table(['00:00:01.000'], speakers: [initials]) do |path|
      EditTableImport.new(@interview, path, :de, false,
        contributions_attributes: { '0' => { id: contribution.id, speaker_designation: '' } }).process
    end
    assert_nil @interview.segments.reload.sole.speaker_id
    assert_nil contribution.reload[:speaker_designation]
  end

  test 'discovers checks and imports edit tables with tab semicolon and comma delimiters' do
    ["\t", ';', ','].each do |delimiter|
      with_table(['00:00:01.000'], delimiter: delimiter) do |path|
        labels = ImportSpeakerLabels.new({ interview: @interview, file_path: path, locale: :de }, edit_table: true).call
        assert_equal ['INT'], labels
        importer = EditTableImport.new(@interview, path, :de)
        assert_equal '00:00:01.000', importer.validate!.sole[:timecode]
        importer.process
        assert_equal '00:00:01.000', @interview.segments.reload.sole.timecode
      end
    end
  end

  test 'reports all malformed timestamps in one email and preserves the interview' do
    reported = []
    render_codes = lambda do |issues, _locale|
      reported.replace(issues)
      issues.map { |issue| issue[:code] }.join("\n")
    end
    ImportValidationMessages.stub(:render, render_codes) do
      original = @interview.segments.pluck(:id, :timecode)
      tapes = @interview.tapes.pluck(:id)
      with_table(['00:01:54.00', '00:61:49.000']) do |path|
        assert_difference 'ActionMailer::Base.deliveries.count', 1 do
          ReadEditTableJob.perform_now(
            interview: @interview, file_path: path, locale: 'de',
            user: User.find_by!(email: 'alice@example.com'), only_references: 'false'
          )
        end
      end
      assert_equal original, @interview.segments.pluck(:id, :timecode)
      assert_equal tapes, @interview.tapes.pluck(:id)
      body = ActionMailer::Base.deliveries.last.text_part.decoded
      assert_equal %w[timecode.milliseconds_format timecode.minutes_out_of_range], reported.map { |issue| issue[:code] }
      assert_equal [2, 3], reported.map { |issue| issue[:location][:row] }
      reported.each { |issue| assert_includes body, issue[:code] }
    end
  end

  test 'rolls back deleted tapes when a write fails after validation' do
    original = @interview.segments.pluck(:id)
    tapes = @interview.tapes.pluck(:id)
    with_table(['00:00:01.000']) do |path|
      importer = EditTableImport.new(@interview, path, :de)
      importer.stub(:import_rows, -> { raise 'write failed' }) do
        assert_raises(RuntimeError) { importer.process }
      end
    end
    assert_equal original, @interview.segments.pluck(:id)
    assert_equal tapes, @interview.tapes.pluck(:id)
  end

  test 'references-only import reports missing target segments clearly' do
    with_table(['99:00:00.000']) do |path|
      error = assert_raises(Timecode::ImportFormatError) do
        EditTableImport.new(@interview, path, :de, true).process
      end
      assert_equal 'segment.not_unique', error.issues.first[:code]
    end
  end

  test 'rejects repeated file timestamps on the same tape regardless of speaker' do
    original = @interview.segments.pluck(:id, :timecode)
    with_table(['00:00:01.000', ' 00:00:01.000 '], speakers: %w[FIRST SECOND]) do |path|
      error = assert_raises(Timecode::ImportFormatError) do
        EditTableImport.new(@interview, path, :de).process
      end
      assert_equal %w[segment.ambiguous segment.ambiguous], error.issues.pluck(:code)
      assert_equal [2, 2], error.issues.map { |issue| issue[:params][:count] }
    end
    assert_equal original, @interview.segments.pluck(:id, :timecode)
  end

  test 'allows the same timestamp on different tapes' do
    with_table(['00:00:01.000', '00:00:01.000'], tape_numbers: [1, 2]) do |path|
      assert_equal 2, EditTableImport.new(@interview, path, :de).validate!.size
    end
  end

  test 'interleaved tape rows retain their explicit tape assignments' do
    timecodes = ['00:00:01.000', '00:00:02.000', '00:00:03.000']
    with_table(timecodes, tape_numbers: [5, 3, 5]) do |path|
      importer = EditTableImport.new(@interview, path, :de)
      assert_equal [5, 3, 5], importer.validate!.map { |row| row[:tape_number].to_i }

      importer.process

      segments = @interview.segments.reload.order(:timecode)
      assert_equal timecodes, segments.map(&:timecode)
      assert_equal [5, 3, 5], segments.map { |segment| segment.tape.number }
      assert_equal [5, 3, 5], segments.map(&:tape_nbr)
    end
  end

  test 'references-only imports do not disambiguate stored timestamps by speaker' do
    first_speaker, second_speaker = @interview.contributions.order(:id).to_a
    first_speaker.update!(speaker_designation: 'FIRST')
    tape = @interview.tapes.find_by!(number: 1)
    [first_speaker.person_id, second_speaker.person_id].each do |speaker_id|
      tape.segments.create!(interview: @interview, timecode: '00:31:15.000', speaker_id: speaker_id)
    end
    with_table(['00:31:15.000'], speakers: ['FIRST']) do |path|
      error = assert_raises(Timecode::ImportFormatError) do
        EditTableImport.new(@interview, path, :de, true).validate!
      end
      assert_equal 'segment.duplicate_existing', error.issues.sole[:code]
      assert_equal 2, error.issues.sole[:params][:count]
      refute error.issues.sole[:params].key?(:speaker)
    end
  end

  test 'register validation uses one project lookup and imports resolved links' do
    entry = DataHelper.registry_entry_with_names(@project)
    queries = []
    subscriber = lambda do |*event|
      sql = event.last[:sql]
      queries << sql if sql.match?(/\ASELECT.*FROM [`"]registry_entries[`"] /i)
    end
    with_table(['00:00:01.000', '00:00:02.000'],
      registry_references: [" #{entry.id} # #{entry.id} ", entry.id.to_s]) do |path|
      importer = EditTableImport.new(@interview, path, :de)
      ActiveSupport::Notifications.subscribed(subscriber, 'sql.active_record') { importer.validate! }
      assert_equal 1, queries.size
      assert importer.sheet.all? { |row| row[:registry_entries] == [entry] }
      importer.process
      @interview.segments.reload.each do |segment|
        assert_equal [entry.id], RegistryReference.where(ref_object: segment).pluck(:registry_entry_id)
      end
    end
  end

  test 'references-only import adds valid project links while retaining segments' do
    entry = DataHelper.registry_entry_with_names(@project)
    segment = @interview.segments.first
    original_segments = @interview.segments.pluck(:id)
    with_table([segment.timecode], registry_references: [entry.id.to_s]) do |path|
      EditTableImport.new(@interview, path, :de, true).process
    end
    assert_equal original_segments, @interview.segments.pluck(:id)
    assert RegistryReference.exists?(ref_object: segment, registry_entry_id: entry.id)
  end

  test 'invalid register links block full and references-only imports before writes' do
    foreign = DataHelper.registry_entry_with_names(Project.find_by!(shortname: 'ohd'))
    missing = RegistryEntry.maximum(:id) + 1
    segment = @interview.segments.first
    original_tapes = @interview.tapes.pluck(:id)
    original_segments = @interview.segments.pluck(:id)
    original_links = RegistryReference.count
    [false, true].each do |only_references|
      with_table([segment.timecode], registry_references: ["#{foreign.id}##{missing}#invalid"]) do |path|
        error = assert_raises(Timecode::ImportFormatError) do
          EditTableImport.new(@interview, path, :de, only_references).process
        end
        issue = error.issues.sole
        assert_equal 'registry.entries_not_found', issue[:code]
        [foreign.id.to_s, missing.to_s, 'invalid'].each { |id| assert_includes issue[:params][:ids], id }
        assert_equal({ row: 2, tape: '1', field: 'registry_references' }, issue[:location])
      end
      assert_equal original_tapes, @interview.tapes.pluck(:id)
      assert_equal original_segments, @interview.segments.pluck(:id)
      assert_equal original_links, RegistryReference.count
    end
  end

  test 'register issues include every affected row alongside timestamp errors' do
    with_table(['invalid', '00:00:02.000'], registry_references: ['bad', 'other']) do |path|
      error = assert_raises(Timecode::ImportFormatError) do
        EditTableImport.new(@interview, path, :de).validate!
      end
      links = error.issues.select { |issue| issue[:code] == 'registry.entries_not_found' }
      assert_equal [2, 3], links.map { |issue| issue[:location][:row] }
      assert_includes error.issues.pluck(:code), 'timecode.milliseconds_format'
    end
  end

  test 'skip mode omits invalid links and retains valid links in both import modes' do
    entry = DataHelper.registry_entry_with_names(@project)
    foreign = DataHelper.registry_entry_with_names(Project.find_by!(shortname: 'ohd'))
    [false, true].each do |only_references|
      segment = @interview.segments.first
      timecode = only_references ? segment.timecode : '00:00:01.000'
      with_table([timecode], registry_references: ["#{entry.id}##{foreign.id}#missing"]) do |path|
        importer = EditTableImport.new(@interview, path, :de, only_references,
          skip_invalid_register_links: 'true')
        importer.process
        warning = importer.warnings.sole
        assert_equal 'registry.entries_skipped', warning[:code]
        assert_equal 2, warning[:params][:count]
        assert_equal "#{foreign.id}, missing", warning[:params][:ids]
        assert_equal({ row: 2, tape: '1', field: 'registry_references' }, warning[:location])
        target = @interview.segments.reload.find_by!(timecode: timecode)
        assert RegistryReference.exists?(ref_object: target, registry_entry_id: entry.id)
        refute RegistryReference.exists?(ref_object: target, registry_entry_id: foreign.id)
      end
      # Avoid testing duplicate links when the next mode updates the imported segment.
      RegistryReference.where(interview: @interview, registry_entry: entry).destroy_all
    end
  end

  test 'a false skip parameter still rejects invalid links' do
    with_table(['00:00:01.000'], registry_references: ['missing']) do |path|
      assert_raises(Timecode::ImportFormatError) do
        EditTableImport.new(@interview, path, :de, skip_invalid_register_links: 'false').process
      end
    end
  end

  test 'completion email reports links skipped by the job after a successful pre-check' do
    deleted = DataHelper.registry_entry_with_names(@project)
    retained = DataHelper.registry_entry_with_names(@project)
    rendered = []
    renderer = lambda do |issues, _locale|
      rendered.replace(issues)
      issues.map { |issue| "#{issue[:code]} #{issue[:params].inspect} #{issue[:location].inspect}" }.join("\n")
    end
    with_table(['00:00:01.000', '00:00:02.000'], registry_references: [deleted.id.to_s, retained.id.to_s]) do |path|
      importer = EditTableImport.new(@interview, path, :de, skip_invalid_register_links: true)
      importer.validate!
      assert_empty importer.warnings
      deleted.destroy!
      ImportValidationMessages.stub(:render, renderer) do
        assert_difference 'ActionMailer::Base.deliveries.count', 1 do
          ReadEditTableJob.perform_now(
            interview: @interview, file_path: path, locale: 'de', skip_invalid_register_links: 'true',
            user: User.find_by!(email: 'alice@example.com')
          )
        end
      end
    end
    assert_equal %w[registry.skipped_summary registry.entries_skipped], rendered.pluck(:code)
    assert_equal 1, rendered.first[:params][:count]
    assert_equal deleted.id.to_s, rendered.last[:params][:ids]
    assert_equal 2, rendered.last[:location][:row]
    assert_equal '1', rendered.last[:location][:tape]
    message = ActionMailer::Base.deliveries.last
    [message.text_part.decoded, message.html_part.decoded].each do |body|
      assert_includes body, 'registry.skipped_summary'
      assert_includes body, 'registry.entries_skipped'
    end
    assert RegistryReference.exists?(registry_entry: retained, interview: @interview)
  end

  test 'extra translation columns warn until their language is assigned as a translation' do
    @interview.interview_languages.where("spec like '%_translation'").destroy_all
    german = Language.find_or_create_by!(code: 'ger') { |language| language.name = 'German' }
    @interview.secondary_language_id = german.id
    @interview.save!
    with_table(['00:00:01.000'], translation_columns: { 'ger' => ['German translation'] }) do |path|
      importer = EditTableImport.new(@interview, path, :de)
      rows = importer.validate!
      warning = importer.translation_column_warnings.sole
      assert_equal 'translation.unassigned_language', warning[:code]
      assert_equal 'ger', warning[:params][:language]
      refute rows.first.key?(:translation_ger)
    end
    @interview.primary_translation_language_id = german.id
    @interview.save!
    with_table(['00:00:01.000'], translation_columns: { 'ger' => ['German translation'] }) do |path|
      importer = EditTableImport.new(@interview, path, :de)
      assert_equal 'German translation', importer.validate!.first[:translation_ger]
      assert_empty importer.translation_column_warnings
    end
  end

  test 'unassigned translation columns warn once per language and skip references-only mode' do
    @interview.interview_languages.where("spec like '%_translation'").destroy_all
    with_table(['00:00:01.000', '00:00:02.000'],
      translation_columns: { 'ger' => ['Text', 'More'], 'rus' => ['Text', 'More'] }) do |path|
      importer = EditTableImport.new(@interview, path, :de, skip_invalid_register_links: true)
      importer.validate!
      assert_equal %w[ger rus], importer.translation_column_warnings.map { |issue| issue[:params][:language] }
      assert_empty importer.warnings
      references = EditTableImport.new(@interview, path, :de, true)
      assert_empty references.translation_column_warnings
    end
  end

  test 'German edit-table headers import in English UI and English headers import in German UI' do
    [[:de, :en], [:en, :de]].each do |header_locale, ui_locale|
      with_table(['00:00:01.000'], header_locale: header_locale,
        translation_columns: { 'ger' => ['German translation'] }) do |path|
        importer = EditTableImport.new(@interview, path, ui_locale)
        row = importer.validate!.sole
        assert_equal '00:00:01.000', row[:timecode]
        assert_equal 'INT', row[:speaker_designation]
        assert_equal 'German translation', row[:translation_ger]
        assert_empty importer.translation_column_warnings
        labels = ImportSpeakerLabels.new({ interview: @interview, file_path: path, locale: ui_locale }, edit_table: true).call
        assert_equal ['INT'], labels
        importer.process
        assert_equal '00:00:01.000', @interview.segments.reload.sole.timecode
      end
    end
  end

  test 'foreign-language extra translation columns still warn about unassigned languages' do
    @interview.interview_languages.where("spec like '%_translation'").destroy_all
    with_table(['00:00:01.000'], header_locale: :de, translation_columns: { 'rus' => ['Text'] }) do |path|
      importer = EditTableImport.new(@interview, path, :en)
      importer.validate!
      assert_equal 'rus', importer.translation_column_warnings.sole[:params][:language]
    end
  end

  test 'translated aliases for the same field are rejected rather than silently selecting a column' do
    with_table(['00:00:01.000']) do |path|
      table = CSV.read(path, **CSV_OPTIONS)
      table.first << @interview.edit_table_headers(:en).fetch(:tape_number)
      table.last << 2
      CSV.open(path, 'w', **CSV_OPTIONS) { |csv| table.each { |row| csv << row } }
      error = assert_raises(Timecode::ImportFormatError) { EditTableImport.new(@interview, path, :en).validate! }
      assert_equal 'file.ambiguous_header', error.issues.sole[:code]
      assert_equal @interview.edit_table_headers(:en).fetch(:tape_number), error.issues.sole[:params][:column]
    end
  end

  test 'missing-header diagnostics retain UI labels and content-language suffixes remain significant' do
    with_table(['00:00:01.000']) do |path|
      table = CSV.read(path, **CSV_OPTIONS)
      heading = @interview.edit_table_headers(:de).fetch(:translation_ger)
      table.first[table.first.index(heading)] = heading.sub('(ger)', '(rus)')
      CSV.open(path, 'w', **CSV_OPTIONS) { |csv| table.each { |row| csv << row } }
      error = assert_raises(Timecode::ImportFormatError) { EditTableImport.new(@interview, path, :en).validate! }
      assert_includes error.issues.map { |issue| issue[:params][:column] },
        @interview.edit_table_headers(:en).fetch(:translation_ger)
    end
  end

  test 'translated header punctuation is literal and cannot act as a regular expression' do
    value = TranslationValue.find_by!(key: 'edit_column_header.tape_number')
    value.update!(value: 'Tape [number].+', locale: :en)
    with_table(['00:00:01.000'], header_locale: :en) do |path|
      importer = EditTableImport.new(@interview, path, :de)
      assert_equal '1', importer.validate!.sole[:tape_number]
      table = CSV.read(path, **CSV_OPTIONS)
      index = table.first.index('Tape [number].+')
      table.first[index] = 'Tape nnn'
      CSV.open(path, 'w', **CSV_OPTIONS) { |csv| table.each { |row| csv << row } }
      assert_raises(Timecode::ImportFormatError) { EditTableImport.new(@interview, path, :de) }
    end
  end

  test 'translation warning matches literal labels with punctuation case and surrounding spaces' do
    @interview.interview_languages.where("spec like '%_translation'").destroy_all
    value = TranslationValue.find_by!(key: 'edit_column_header.translation')
    value.update!(value: 'Translation [text].+', locale: :en)
    with_table(['00:00:01.000'], header_locale: :en, translation_columns: { 'rus' => ['Text'] }) do |path|
      table = CSV.read(path, **CSV_OPTIONS)
      index = table.first.index('Translation [text].+ (rus)')
      table.first[index] = ' translation [TEXT].+ ( RUS ) '
      CSV.open(path, 'w', **CSV_OPTIONS) { |csv| table.each { |row| csv << row } }
      importer = EditTableImport.new(@interview, path, :de)
      importer.validate!
      assert_equal 'rus', importer.translation_column_warnings.sole[:params][:language]
      table.first[index] = 'Translation ttt (rus)'
      CSV.open(path, 'w', **CSV_OPTIONS) { |csv| table.each { |row| csv << row } }
      importer.validate!
      assert_empty importer.translation_column_warnings
    end
  end

  private

  # Writes an editing table with the interview's exported headers.
  # @param timecodes [Array<String>] Timecodes to place in consecutive rows
  # @param tape_numbers [Array<Integer>, nil] Optional tape number for each row
  # @param speakers [Array<String>, nil] Optional speaker designation for each row
  # @param registry_references [Array<String>, nil] Register IDs for each row, separated by #
  # @param translation_columns [Hash{String => Array<String>}] Extra translation columns by language code
  # @param header_locale [Symbol] Language of exported header labels
  # @param delimiter [String] CSV column separator
  # @yieldparam path [String] Temporary CSV path
  # @return [void]
  def with_table(timecodes, tape_numbers: nil, speakers: nil, registry_references: nil, translation_columns: {}, header_locale: :de, delimiter: CSV_OPTIONS.fetch(:col_sep))
    Tempfile.create(['edit-table', '.csv']) do |file|
      header = CSV.parse(EditTableImportTemplate.new(@interview, header_locale).csv, **CSV_OPTIONS).first
      csv = CSV.new(file, **CSV_OPTIONS.merge(col_sep: delimiter))
      translation_columns.each_key do |code|
        heading = "#{TranslationValue.for('edit_column_header.translation', header_locale)} (#{code})"
        header << heading unless header.include?(heading)
      end
      csv << header
      timecodes.each_with_index do |timecode, index|
        values = [tape_numbers ? tape_numbers[index] : 1, timecode, speakers ? speakers[index] : 'INT']
        values[@interview.edit_table_header_columns.index('registry_references')] = registry_references[index] if registry_references
        translation_columns.each do |code, texts|
          heading = "#{TranslationValue.for('edit_column_header.translation', header_locale)} (#{code})"
          values[header.index(heading)] = texts[index]
        end
        csv << values
      end
      csv.flush
      yield file.path
    end
  end
end
