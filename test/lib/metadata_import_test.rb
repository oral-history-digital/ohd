require 'test_helper'

class MetadataImportTest < ActiveSupport::TestCase

  setup do
    DataHelper.metadata_import_translations
    Person.destroy_all
    Interview.destroy_all
    @language = Language.find_or_create_by(code: "ger", name: "Deutsch")
    Language.find_or_create_by(code: "pol", name: "Polnisch")
    Language.find_or_create_by(code: "fre", name: "Französisch")

    @project = DataHelper.project_with_contribution_types_and_metadata_fields

    # create files with valid archive_id for @project
    metadata_import_template = File.read('test/files/metadata-import-template.csv')
    metadata_import_template = metadata_import_template.sub('mog900', "#{@project.shortname}900")
    File.write('test/files/metadata-import-template-tmp.csv', metadata_import_template)

    metadata_update_template = File.read('test/files/metadata-update-template.csv')
    metadata_update_template = metadata_update_template.sub('mog900', "#{@project.shortname}900")
    File.write('test/files/metadata-update-template-tmp.csv', metadata_update_template)
  end

  teardown do
    File.delete('test/files/metadata-import-template-tmp.csv')
    File.delete('test/files/metadata-update-template-tmp.csv')
  end

  test 'processing a file should create people and metadata from file entries' do
    MetadataImport.new('test/files/metadata-import-template-tmp.csv', @project, :de).process
    assert_equal 6, Person.count

    interview = Interview.last
    assert_equal "ger", interview.language.code
    assert_equal "pol", interview.secondary_language.code
    assert_equal "eng", interview.primary_translation_language.code
    assert_equal "fre", interview.secondary_translation_language.code
    assert_equal "03/03/20", interview.interview_date
    assert_equal "2018", interview.publication_date
    assert_equal "video", interview.media_type
    assert_equal 9000, interview.duration
    assert_equal "am Abend sah man die Wolken", interview.observations
    assert_equal 3, interview.tape_count
    assert_equal "ging ganz gut", interview.description
    assert_equal "Ein Hinweis zum Import", interview.notes

    interviewee = interview.interviewees.first
    assert_equal 'Maria', interviewee.first_name
    assert_equal 'Schmid', interviewee.last_name
    assert_equal 'Huber', interviewee.birth_name
    assert_equal 'Meyer', interviewee.alias_names
    assert_equal 'Laura', interviewee.other_first_names
    assert_equal 'Irene', interviewee.pseudonym_first_name
    assert_equal 'Falsch', interviewee.pseudonym_last_name
    assert_equal true, interviewee.use_pseudonym
    assert_equal 'nette alte Dame', interviewee.description
    assert_equal '01/01/01', interviewee.date_of_birth
    assert_equal 'Geboren und gestorben', interviewee.biographical_entries.first.text
    assert_equal 'public', interviewee.biographical_entries.first.workflow_state

    assert_equal 'Matilda', interview.interviewers.first.first_name
    assert_equal 'Gelb', interview.interviewers.first.last_name
    assert_equal 'Marta', interview.transcriptors.first.first_name
    assert_equal 'Rot', interview.transcriptors.first.last_name
    assert_equal 'Uwe', interview.translators.first.first_name
    assert_equal 'Blau', interview.translators.first.last_name
    assert_equal 'Hans', interview.researchs.first.first_name
    assert_equal 'Sack', interview.researchs.first.last_name
    assert_equal 'Alfred', interview.cinematographers.first.first_name
    assert_equal 'Baum', interview.cinematographers.first.last_name

    interviewee_birth_location = interview.interviewee.registry_references.joins(:registry_reference_type).where("registry_reference_types.code = ?", 'birth_location').first.registry_entry
    interview_location = interview.registry_references.joins(:registry_reference_type).where("registry_reference_types.code = ?", 'interview_location').first.registry_entry

    places = @project.registry_entries.where(code: 'places').first
    deutschland = places.find_descendant_by_name('Deutschland', :de)
    berlin = deutschland.find_descendant_by_name('Berlin', :de)
    bayern = places.find_descendant_by_name('Bayern', :de)
    attenhofen = bayern.find_descendant_by_name('Attenhofen', :de)

    assert_equal berlin, interviewee_birth_location
    assert_equal attenhofen, interview_location
    assert_includes places.children, deutschland
    assert_includes places.children, bayern
    assert_includes bayern.children, attenhofen
    assert_includes deutschland.children, berlin
  end

  test 'processing a file should update people and metadata from file entries' do
    MetadataImport.new('test/files/metadata-update-template-tmp.csv', @project, :de).process
    assert_equal 6, Person.count

    interview = Interview.last
    assert_equal "ger", interview.language.code
    assert_equal "pol", interview.secondary_language.code
    assert_equal "eng", interview.primary_translation_language.code
    assert_equal "fre", interview.secondary_translation_language.code
    assert_includes interview.alpha3s, 'pol'
    assert_equal "05/03/20", interview.interview_date
    assert_equal "2019", interview.publication_date
    assert_equal "audio", interview.media_type
    assert_equal 9600, interview.duration
    assert_equal "am Abend sah man die Schwalben", interview.observations
    assert_equal "ging besser", interview.description
    assert_equal "Ein aktualisierter Hinweis", interview.notes
    assert_equal 5, interview.tape_count

    interviewee = interview.interviewees.first
    assert_equal 'Malehne', interviewee.first_name
    assert_equal 'Schmidt', interviewee.last_name
    assert_equal 'Hubertus', interviewee.birth_name
    assert_equal 'Meier', interviewee.alias_names
    assert_equal 'Linda', interviewee.other_first_names
    assert_equal 'Maria', interviewee.pseudonym_first_name
    assert_equal 'Richtig', interviewee.pseudonym_last_name
    assert_equal false, interviewee.use_pseudonym
    assert_equal 'gemeine Frau', interviewee.description
    assert_equal '01/02/01', interviewee.date_of_birth
    assert_equal 'Geboren, gelebt und gestorben', interviewee.biographical_entries.first.text
    assert_equal 'unshared', interviewee.biographical_entries.first.workflow_state

    assert_equal 'Mareike', interview.interviewers.first.first_name
    assert_equal 'Orange', interview.interviewers.first.last_name
    assert_equal 'Mila', interview.transcriptors.first.first_name
    assert_equal 'Lila', interview.transcriptors.first.last_name
    assert_equal 'Ulrich', interview.translators.first.first_name
    assert_equal 'Grün', interview.translators.first.last_name
    assert_equal 'Heinrich', interview.researchs.first.first_name
    assert_equal 'Stein', interview.researchs.first.last_name
    assert_equal 'Ida', interview.cinematographers.first.first_name
    assert_equal 'Strauch', interview.cinematographers.first.last_name

    interviewee_birth_location = interview.interviewee.registry_references.joins(:registry_reference_type).where("registry_reference_types.code = ?", 'birth_location').first.registry_entry
    interview_location = interview.registry_references.joins(:registry_reference_type).where("registry_reference_types.code = ?", 'interview_location').first.registry_entry

    places = @project.registry_entries.where(code: 'places').first
    frankreich = places.find_descendant_by_name('Frankreich', :de)
    paris = frankreich.find_descendant_by_name('Paris', :de)
    badenwurttemberg = places.find_descendant_by_name('Baden-Württemberg', :de)
    stuttgart = badenwurttemberg.find_descendant_by_name('Stuttgart', :de)

    assert_equal paris, interviewee_birth_location
    assert_equal stuttgart, interview_location
    assert_includes places.children, frankreich
    assert_includes places.children, badenwurttemberg
    assert_includes badenwurttemberg.children, stuttgart
    assert_includes frankreich.children, paris
  end

  test 'processing a file should set title, transcript note and events' do
    event_type = EventType.create!(project: @project, code: 'birth', name: 'Geburt')
    headers = MetadataImportTemplate.new(@project, :de).csv.parse_csv(col_sep: "\t")
    row = Array.new(headers.length, '')
    row[headers.index('Interview-ID')] = "#{@project.shortname}901"
    row[headers.index('Titel')] = 'Prof.'
    row[headers.index('Medientyp')] = 'video'
    row[headers.index('Hinweis')] = 'Ein Hinweis zum Transkript'
    row[headers.index('Hinweis im Transkript-PDF anzeigen')] = 'true'
    row[headers.index('Geburt Anzeigedatum')] = 'Frühjahr 1950'
    row[headers.index('Geburt Anfangsdatum (mm/dd/yyyy)')] = '03/04/1950'
    row[headers.index('Geburt Enddatum (mm/dd/yyyy)')] = '03/06/1950'
    file = 'test/files/metadata-events-tmp.csv'
    File.write(file, [headers, row].map { |r| r.join("\t") }.join("\n"))

    MetadataImport.new(file, @project, :de).process

    interview = Interview.find_by_archive_id("#{@project.shortname}901")
    assert_equal 'Ein Hinweis zum Transkript', interview.notes
    assert_equal true, interview.include_notes_in_transcript_pdf
    assert_equal 'professor', interview.interviewee.title
    event = interview.interviewee.events.find_by(event_type_id: event_type.id)
    assert_equal Date.new(1950, 3, 4), event.start_date
    assert_equal Date.new(1950, 3, 6), event.end_date
    assert_equal 'Frühjahr 1950', event.display_date(:de)
  ensure
    File.delete(file) if file && File.exist?(file)
  end

  test 'processing a row with an invalid archive_id fails with the archive_id and validation error' do
    headers = MetadataImportTemplate.new(@project, :de).csv.parse_csv(col_sep: "\t")
    row = Array.new(headers.length, '')
    row[headers.index('Interview-ID')] = "#{@project.shortname}90001"
    row[headers.index('Medientyp')] = 'video'
    row[headers.index('Vorname')] = 'Maria'
    row[headers.index('Nachname')] = 'Schmid'
    file = 'test/files/metadata-invalid-archive-id-tmp.csv'
    File.write(file, [headers, row].map { |r| r.join("\t") }.join("\n"))

    error = assert_raises(RuntimeError) do
      MetadataImport.new(file, @project, :de).process
    end
    assert_includes error.message, "#{@project.shortname}90001"
    assert_includes error.message, "not a valid archive_id in this project"
    assert_nil Interview.find_by_archive_id("#{@project.shortname}90001")
  ensure
    File.delete(file) if file && File.exist?(file)
  end

end
