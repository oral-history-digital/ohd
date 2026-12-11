require 'test_helper'

class MetadataImportTemplateTest < ActiveSupport::TestCase

  setup do
    DataHelper.metadata_import_translations
  end

    #assert_equal "Interview-ID\tOriginalsignatur\tErste Sprache\tZweite Sprache\tErste Übersetzungssprache\tSammlung\tInterview-Datum\tMedientyp\tDauer\tProtokoll\tBeschreibung\tAnzahl der Bänder\tLink\tHinweis im Transkript-PDF anzeigen\tTitel\tVorname\tNachname\tGeburtsname\tWeitere Namen\tWeitere Vornamen\tPseudonym Vorname\tPseudonym Nachname\tPseudonym benutzen\tPersonenbeschreibung\tGeschlecht\tGeburtsdatum\tBiographie\tBiographie öffentlich\tInterviewführung\tÜbersetzung\tTranskription\tErschließung\tKamera\tGeburtsort\tGeburtsort (direkter Oberbegriff)\tInterviewort\tInterviewort (direkter Oberbegriff)", @rows[0]

  test 'basic generation should contain all base column-headers' do
    @project = DataHelper.test_project(shortname: 'mdt')
    @csv = MetadataImportTemplate.new(@project, :de).csv
    expected_headers = [
      "Interview-ID", "Originalsignatur", "Sprache",
      "Zweite Sprache", "Erste Übersetzungssprache", "Zweite Übersetzungssprache", "Sammlung", 
      "Interview-Datum", "Veröffentlichungsjahr", "Medientyp", "Dauer", "Protokoll", 
      "Beschreibung (Interview)", "Anzahl der Bänder", "Link", "Hinweis",
      "Hinweis im Transkript-PDF anzeigen",
      "Titel", "Vorname", "Nachname", "Geburtsname", "Weitere Namen", 
      "Weitere Vornamen", "Pseudonym Vorname", "Pseudonym Nachname", 
      "Pseudonym benutzen", "Personenbeschreibung", "Geschlecht", 
      "Geburtsdatum", "Biographie", "Biographie öffentlich", 
      #"Interviewführung", "Übersetzung", "Transkription", "Erschließung", "Kamera"
    ]
    assert_equal expected_headers, @csv.parse_csv(col_sep: "\t")
  end

  test 'should contain all base column-headers and columns for registry_reference_type-metadata_fields' do
    @project = DataHelper.project_with_contribution_types_and_metadata_fields
    @csv = MetadataImportTemplate.new(@project, :de).csv
    expected_headers = [
      "Interview-ID", "Originalsignatur", "Sprache",
      "Zweite Sprache", "Erste Übersetzungssprache", "Zweite Übersetzungssprache", "Sammlung", 
      "Interview-Datum", "Veröffentlichungsjahr", "Medientyp", "Dauer", "Protokoll", 
      "Beschreibung (Interview)", "Anzahl der Bänder", "Link", "Hinweis",
      "Hinweis im Transkript-PDF anzeigen",
      "Titel", "Vorname", "Nachname", "Geburtsname", "Weitere Namen", 
      "Weitere Vornamen", "Pseudonym Vorname", "Pseudonym Nachname", 
      "Pseudonym benutzen", "Personenbeschreibung", "Geschlecht", 
      "Geburtsdatum", "Biographie", "Biographie öffentlich", 
      "Interviewführung", "Übersetzung", "Transkription", 
      "Erschließung", "Kamera", "Geburtsort", "Geburtsort (direkter Oberbegriff)", 
      "Interviewort", "Interviewort (direkter Oberbegriff)"
    ]
    assert_equal expected_headers, @csv.parse_csv(col_sep: "\t")
  end

  test 'should contain title, transcript note and event type columns' do
    @project = DataHelper.project_with_contribution_types_and_metadata_fields
    event_type = EventType.create!(project: @project, code: 'birth', name: 'Geburt')
    headers = MetadataImportTemplate.new(@project, :de).csv.parse_csv(col_sep: "\t")

    assert_includes headers, 'Titel'
    assert_includes headers, 'Hinweis'
    assert_includes headers, 'Hinweis im Transkript-PDF anzeigen'
    assert_includes headers, 'Geburt Anzeigedatum'
    assert_includes headers, 'Geburt Anfangsdatum (mm/dd/yyyy)'
    assert_includes headers, 'Geburt Enddatum (mm/dd/yyyy)'
    assert_equal MetadataImportTemplate.event_column_key(event_type.id, :start_date),
      MetadataImportTemplate.new(@project, :de).columns_hash.key('Geburt Anfangsdatum (mm/dd/yyyy)')
  end

  test 'should not contain event columns for projects without event types' do
    @project = DataHelper.test_project(shortname: 'mdu')
    headers = MetadataImportTemplate.new(@project, :de).csv.parse_csv(col_sep: "\t")
    refute headers.any? { |h| h.end_with?('(mm/dd/yyyy)') }
  end

end
