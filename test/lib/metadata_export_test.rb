require 'test_helper'

class MetadataExportTest < ActiveSupport::TestCase
  setup do
    DataHelper.metadata_import_translations
    @project = DataHelper.project_with_contribution_types_and_metadata_fields
    @interview = DataHelper.interview_with_everything(@project, 1)

    germany = DataHelper.registry_entry_with_names(@project)

    # interview-location registry_reference
    RegistryReference.create(
      registry_entry: germany,
      interview: @interview,
      registry_reference_type_id: @project.registry_reference_types.where(code: 'interview_location').first.id,
      ref_object_id: @interview.id,
      ref_object_type: 'Interview',
      ref_position: 0,
      workflow_state: 'checked'
    )

    # birth-location registry_reference
    RegistryReference.create(
      registry_entry: germany,
      interview: @interview,
      registry_reference_type_id: @project.registry_reference_types.where(code: 'birth_location').first.id,
      ref_object_id: @interview.interviewee.id,
      ref_object_type: 'Person',
      ref_position: 0,
      workflow_state: 'checked'
    )

    @csv = MetadataExport.new([@interview.archive_id], @project, :de).process
    @rows = @csv.split(/\n/)
    @first_row_entries = @rows[1].split(/\t/)
  end

  test 'should export title, transcript note and event dates' do
    I18n.with_locale(:de) do
      @interview.update!(include_notes_in_transcript_pdf: true, notes: 'Ein Hinweis zum Interview')
    end
    @interview.interviewee.update!(title: :professor_with_promotion)
    event_type = EventType.create!(project: @project, code: 'birth', name: 'Geburt')
    Event.create!(eventable: @interview.interviewee, event_type: event_type,
      start_date: Date.new(1950, 3, 4), end_date: Date.new(1950, 3, 6), display_date: 'Frühjahr 1950')

    csv = MetadataExport.new([@interview.archive_id], @project, :de).process
    headers = csv.split(/\n/).first.split(/\t/)
    row = csv.split(/\n/)[1].split(/\t/)

    assert_equal 'Ein Hinweis zum Interview', row[headers.index('Hinweis')]
    assert_equal 'Prof. Dr.', row[headers.index('Titel')]
    assert_equal 'true', row[headers.index('Hinweis im Transkript-PDF anzeigen')]
    assert_equal 'Frühjahr 1950', row[headers.index('Geburt Anzeigedatum')]
    assert_equal '03/04/1950', row[headers.index('Geburt Anfangsdatum (mm/dd/yyyy)')]
    assert_equal '03/06/1950', row[headers.index('Geburt Enddatum (mm/dd/yyyy)')]
  end

  test 'should write a csv containing all relevant data' do
    assert_equal "Interview-ID\tOriginalsignatur\tSprache\tZweite Sprache\tErste Übersetzungssprache\tZweite Übersetzungssprache\tSammlung\tInterview-Datum\tVeröffentlichungsjahr\tMedientyp\tDauer\tProtokoll\tBeschreibung (Interview)\tAnzahl der Bänder\tLink\tHinweis\tHinweis im Transkript-PDF anzeigen\tTitel\tVorname\tNachname\tGeburtsname\tWeitere Namen\tWeitere Vornamen\tPseudonym Vorname\tPseudonym Nachname\tPseudonym benutzen\tPersonenbeschreibung\tGeschlecht\tGeburtsdatum\tBiographie\tBiographie öffentlich\tInterviewführung\tÜbersetzung\tTranskription\tErschließung\tKamera\tGeburtsort\tGeburtsort (direkter Oberbegriff)\tInterviewort\tInterviewort (direkter Oberbegriff)", @rows[0]

    assert_equal @interview.archive_id, @first_row_entries[0]
    assert_equal @interview.signature_original.to_s, @first_row_entries[1]
    assert_equal @interview.language.name(:de), @first_row_entries[2]
    assert_equal @interview.secondary_language.name(:de), @first_row_entries[3]
    assert_equal @interview.primary_translation_language.name(:de), @first_row_entries[4]
    assert_equal @interview.secondary_translation_language.name(:de), @first_row_entries[5]
    assert_equal @interview.collection.name(:de), @first_row_entries[6]
    assert_equal @interview.interview_date.to_s, @first_row_entries[7]
    assert_equal @interview.publication_date.to_s, @first_row_entries[8]
    assert_equal @interview.media_type, @first_row_entries[9]
    assert_equal Timecode.new(@interview.duration).timecode, @first_row_entries[10]
    assert_equal @interview.observations(:de), @first_row_entries[11]
    assert_equal @interview.description(:de), @first_row_entries[12]
    assert_equal @interview.tape_count.to_s, @first_row_entries[13]
    assert_equal @interview.links.join(', '), @first_row_entries[14]
    assert_equal "", @first_row_entries[15]
    assert_equal @interview.interviewee.first_name, @first_row_entries[18]
    assert_equal @interview.interviewee.last_name, @first_row_entries[19]
    assert_equal @interview.interviewee.birth_name, @first_row_entries[20]
    assert_equal @interview.interviewee.alias_names, @first_row_entries[21]
    assert_equal @interview.interviewee.other_first_names, @first_row_entries[22]
    assert_equal @interview.interviewee.pseudonym_first_name, @first_row_entries[23]
    assert_equal @interview.interviewee.pseudonym_last_name, @first_row_entries[24]
    assert_equal @interview.interviewee.use_pseudonym.to_s, @first_row_entries[25]
    assert_equal @interview.interviewee.description(:de), @first_row_entries[26]
    assert_equal @interview.interviewee.gender, @first_row_entries[27]
    assert_equal @interview.interviewee.date_of_birth.to_s, @first_row_entries[28]
    assert_equal @interview.interviewee.biography(:de), @first_row_entries[29]
    assert_equal @interview.interviewee.biography_public?.to_s, @first_row_entries[30]
    assert_equal @interview.interviewers.map { |c| "#{c.last_name}, #{c.first_name}" }.join('#').to_s, @first_row_entries[31]
    assert_equal @interview.translators.map { |c| "#{c.last_name}, #{c.first_name}" }.join('#').to_s, @first_row_entries[32]
    assert_equal @interview.transcriptors.map { |c| "#{c.last_name}, #{c.first_name}" }.join('#').to_s, @first_row_entries[33]
    assert_equal @interview.researchs.map { |c| "#{c.last_name}, #{c.first_name}" }.join('#').to_s, @first_row_entries[34]
    assert_equal @interview.cinematographers.map { |c| "#{c.last_name}, #{c.first_name}" }.join('#').to_s, @first_row_entries[35]
    assert_equal "Deutschland", @first_row_entries[36]
    assert_equal "Deutschland", @first_row_entries[38]
  end
end

