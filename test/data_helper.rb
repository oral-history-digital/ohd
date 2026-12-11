module DataHelper
  def self.test_data
    I18n.locale = :en

    language = Language.create!(
      code: 'eng',
      name: 'English'
    )

    project = test_project
    ohd_project_attributes = {
      shortname: 'ohd',
      domain: 'http://test.portal.oral-history.localhost:47001',
      archive_domain: 'http://test.portal.oral-history.localhost:47001',
      name: 'OHD',
      introduction: 'This is the test OHD archive of the oral history digital project…',
      registry_reference_types: [
        RegistryReferenceType.create(
          code: "level_of_indexing_ohd",
          children_only: false,
          use_in_transcript: false,
          name: "Erschließungsgrad (oh.d)"
        ),
        RegistryReferenceType.create(
          code: "subjects_ohd",
          children_only: false,
          use_in_transcript: false,
          name: "Thema (oh.d)"
        ),
        RegistryReferenceType.create(
          code: "countries_ohd",
          children_only: false,
          use_in_transcript: false,
          name: "Länder (oh.d)"
        ),
      ]
    }
    ohd = test_project(ohd_project_attributes)

    jdupont = Person.create!(
      project: project,
      first_name: 'Jean',
      last_name: 'Dupont'
    )

    mrossi = Person.create!(
      project: project,
      first_name: 'Mario',
      last_name: 'Rossi'
    )

    #registry = test_registry(project)
    germany = registry_entry_with_names(project)
    france = registry_entry_with_names(project, {de: 'Frankreich', ru: 'Фра́нция'})
    poland = registry_entry_with_names(project, {de: 'Polen', ru: 'По́льша'})

    ct = test_contribution_type(project)
    i = test_interview(project)

    #root_registry_entry = RegistryEntry.create!(
      #project_id: project.id,
      #code: 'root',
      #workflow_state: 'public'
    #)

    #ohd_registry = test_registry(ohd)

    # default_registry_name_type = RegistryNameType.find_by!(code: "spelling")

    # RegistryName.create(
    #   registry_entry_id: root_registry_entry.id,
    #   registry_name_type_id: default_registry_name_type.id,
    #   name_position: 0,
    #   descriptor: I18n.t('registry', locale: project.default_locale),
    #   locale: project.default_locale
    # )

    # ['places', 'people', 'subjects'].each do |code|
    #   entry = RegistryEntry.create(
    #     project_id: project.id,
    #     code: code,
    #     workflow_state: 'public'
    #   )

    #   registry_name = RegistryName.create(
    #     registry_entry_id: entry.id,
    #     registry_name_type_id: default_registry_name_type.id,
    #     name_position: 0,
    #   )

    #   # add_translations(registry_name, 'descriptor', code)

    #   RegistryHierarchy.find_or_create_by(
    #     ancestor_id: root_registry_entry.id,
    #     descendant_id: entry.id
    #   )
    # end

    RegistryReferenceType.create(
      code: 'birth_location',
      name: 'Birth location',
      registry_entry_id: project.registry_entries.where(code: 'root').first.id,
      project_id: project.id,
      use_in_transcript: true,
    )

    NormDataProvider.create name: 'gnd', url_without_id: 'https://d-nb.info/gnd/'
    NormDataProvider.create name: 'osm', url_without_id: 'https://www.openstreetmap.org/'
    NormDataProvider.create name: "wikidata", url_without_id: "http://www.wikidata.org/entity/"
    NormDataProvider.create name: "geonames", url_without_id: "https://www.geonames.org/"
    NormDataProvider.create name: "factgrid", url_without_id: "https://database.factgrid.de/wiki/Item:"

    institution = Institution.create!(
      name: "Test Institute",
      shortname: 'test_inst',
      projects: [project]
    )

    admin = User.new(
      login: 'alice@example.com',
      email: 'alice@example.com',
      password: 'Password123!',
      password_confirmation: 'Password123!',
      first_name: 'Alice',
      last_name: 'Henderson',
      admin: true,
      tos_agreement: true,
      tos_agreed_at: DateTime.now,
      priv_agreement: true,
      country: 'Germany',
      street: 'Am Lindenbaum 3',
      city: 'Berlin',
      default_locale: 'en'
    )
    admin.skip_confirmation_notification!
    admin.save!
    admin.confirm
    admin.afirm!

    jdoe = User.new(
      login: 'john@example.com',
      email: 'john@example.com',
      password: 'Password123!',
      password_confirmation: 'Password123!',
      first_name: 'John',
      last_name: 'Doe',
      tos_agreement: true,
      tos_agreed_at: DateTime.now,
      priv_agreement: true,
      country: 'France',
      street: '3 rue des Petits Champs',
      city: 'Paris',
      default_locale: 'en'
    )
    jdoe.skip_confirmation_notification!
    jdoe.save!
    jdoe.confirm
    jdoe.afirm!

    file = "#{Rails.root}/test/translations.sql"
    r, w = IO.pipe
    spawn('rails', 'db', '-p', in: r)
    w.write(IO.read(file))
    w.close
    sleep 2
    TranslationValue.last.touch
  end

  def self.test_project(attribs = {})
    attribs.reverse_merge!(
      shortname: 'test',
      domain: 'http://test.portal.oral-history.localhost:47001',
      archive_domain: 'http://test.portal.oral-history.localhost:47001',
      available_locales: ['en'],
      default_locale: 'en',
      contact_email: 'info@example.com',
      aspect_x: 16,
      aspect_y: 9,
      archive_id_number_length: 3,
      primary_color: '#336699',
      secondary_color: '#660033',
      has_map: false,
      is_catalog: false,
      has_newsletter: false,
      fullname_on_landing_page: false,
      view_modes: ['grid', 'list'],
      name: 'The test archive',
      introduction: 'This is the test archive of the oral history digital project…',
      more_text: 'more text?',
      landing_page_text: 'This is the landing page. Register please.',
      workflow_state: 'public',
    )

    project = Project.create! attribs
    
    # Create registry name types after project creation to associate them properly
    project.registry_name_types.create!(
      code: 'spelling',
      name: 'Bezeichner',
      order_priority: 3
    )
    project.registry_name_types.create!(
      code: 'ancient',
      name: 'Ehemalige Bezeichnung',
      order_priority: 3
    )
    registry = test_registry(project)
    project
  end

  # Writes the TranslationValues used by the metadata import template, export and import.
  #
  # @return [void]
  def self.metadata_import_translations
    TranslationValue.create_or_update_for_key('activerecord.attributes.interview.include_notes_in_transcript_pdf', {
      de: 'Hinweis im Transkript-PDF anzeigen', en: 'Show note in transcript PDF'
    })
    TranslationValue.create_or_update_for_key('metadata_labels.notes', { de: 'Hinweis', en: 'Note' })
    TranslationValue.create_or_update_for_key('activerecord.attributes.person.title', {
      de: 'Titel', en: 'Title'
    })
    {
      doctor: ['Dr.', 'Dr.'],
      professor: ['Prof.', 'Prof.'],
      professor_with_promotion: ['Prof. Dr.', 'Prof. Dr.']
    }.each do |title, (de, en)|
      TranslationValue.create_or_update_for_key("modules.person.abbr_titles.#{title}_female", { de: de, en: en })
      TranslationValue.create_or_update_for_key("modules.person.abbr_titles.#{title}_male", { de: de, en: en })
    end
    TranslationValue.create_or_update_for_key('activerecord.attributes.event.display_date', { de: 'Anzeigedatum', en: 'Display date' })
    TranslationValue.create_or_update_for_key('activerecord.attributes.event.start_date', { de: 'Anfangsdatum', en: 'Start date' })
    TranslationValue.create_or_update_for_key('activerecord.attributes.event.end_date', { de: 'Enddatum', en: 'End date' })
  end

  def self.project_with_contribution_types_and_metadata_fields
    project = test_project(
      shortname: ('a'..'z').to_a.shuffle[0,4].join,
      available_locales: ['ru', 'de']
    )

    %w(interviewee interviewer translator transcriptor research cinematographer).each do |code|
      use_in_export = code != 'interviewee'
      ContributionType.create(project: project, code: code, use_in_export: use_in_export)
    end

    places = RegistryEntry.create! code: 'places', project: project, workflow_state: 'public'

    {
      birth_location: 'Geburtsort',
      interview_location: 'Interviewort'
    }.each do |code, name|
      registry_reference_type = RegistryReferenceType.create!(
        registry_entry: places,
        project: project,
        name: name,
        code: code
      )
      MetadataField.create!(
        registry_reference_type: registry_reference_type,
        ref_object_type: code == :birth_location ? 'Person' : 'Interview',
        source: 'RegistryReferenceType',
        project: project,
        use_in_metadata_import: true,
        label: name,
        name: code
      )
    end
    RegistryNameType.create(
      code: "spelling",
      name: "Bezeichner",
      project: project
    )
    project
  end

  def self.interview_with_everything(project, archive_id_number=1, with_segments=true)
    attributes = {
      archive_id: "#{project.shortname}#{format('%03d', archive_id_number)}",
      media_type: 'video',
      observations: '1\nInternational Slave- und Forced Labourers Documentation Project – Internationales Sklaven- und Zwangsarbeiter Befragungsprojekt\nInterview mit Adamez Konstantin Wojtowitsch\nProtokoll\nAudiointerview am 10. September 2005 in Minsk \t\n(Weißrussland/Belarus)\nAdresse: Wohnung von Adamez Konstantin Wojtowitsch',
      description: 'an einem Sonntag ...',
      collection: Collection.create!(name: 'Test collection', project: project),
      links: ['http://bla.de'],
      interview_date: '2.3.1978',
      signature_original: 'karlheinz23',
    }

    interview = Interview.create!(
      attributes.merge(
        project: project,
        interview_languages: [
          InterviewLanguage.new(
            language: Language.find_or_create_by!(code: 'rus') { |language| language.name = 'Russisch' },
            spec: 'primary'
          ),
          InterviewLanguage.new(
            language: Language.find_or_create_by!(code: 'pol') { |language| language.name = 'Polnisch' },
            spec: 'secondary'
          ),
          InterviewLanguage.new(
            language: Language.find_or_create_by!(code: 'ger') { |language| language.name = 'Deutsch' },
            spec: 'primary_translation'
          ),
          InterviewLanguage.new(
            language: Language.find_or_create_by!(code: 'eng') { |language| language.name = 'Englisch' },
            spec: 'secondary_translation'
          )
        ],
      )
    )

    {interviewer: 'INT', interviewee: 'AB', cinematographer: 'KAM'}.each do |code, speaker_designation|
      person = person_with_biographical_entries(project)

      Contribution.create!(
        interview: interview,
        speaker_designation: speaker_designation,
        person: person,
        contribution_type_id: ContributionType.find_by(code: code, project: project).id
      )
    end

    photo = photo_with_translation(interview)

    first_tape = Tape.create!(interview: interview, number: 1, media_id: "#{interview.archive_id}_02_01")
    second_tape = Tape.create!(interview: interview, number: 2, media_id: "#{interview.archive_id}_02_02")

    first_speaker = interview.interviewers.first
    second_speaker = interview.interviewee

    germany = registry_entry_with_names(project)
    france = registry_entry_with_names(project, {de: 'Frankreich', ru: 'Фра́нция'})
    poland = registry_entry_with_names(project, {de: 'Polen', ru: 'По́льша'})

    if with_segments
      segment_with_everything(
        "00:00:02.000",
        interview,
        first_tape,
        first_speaker,
        [{
          locale: :rus,
          text: "Итак, сегодня 10-ое сентября 2005-го года, и мы находимся в гостях у Константина Войтовича Адамца",
          mainheading: "Вступление",
          subheading: nil
        }, {
          locale: :ger,
          text: "Also gut, heute ist der 10. September 2005, und wir sind bei Konstantin Woitowitsch Adamez",
          mainheading: "Einleitung",
          subheading: nil,
        }],
        [germany],
        [
          {
            locale: :ger,
            text: "Hauptsitz Berlin Filiale für die Eisenerzgewinnung in Elsass-Lothringen",
          },
          {
            locale: :rus,
            text: "Главное местонахождение — Берлин Филиал по добыче"
          }
        ]
      )
      segment_with_everything(
        "00:02:02.000",
        interview,
        second_tape,
        second_speaker,
        [{
          locale: :rus,
          text: "И, я бы попросил Вас, Константин Войтович, расскажите, пожалуйста, историю Вашей жизни",
          mainheading: nil,
          subheading: "жизнь"
        }, {
          locale: :ger,
          text: "Und ich würde Sie bitten, Konstantin Woitowitsch, erzählen Sie bitte Ihre Lebensgeschichte",
          mainheading: nil,
          subheading: "Leben",
        }],
        [france, poland],
        [
          {
            locale: :ger,
            text: "Für die Unterbringung der Ostarbeiter errichtetes Barackenlager"
          },
          {
            locale: :rus,
            text: "Построенный для размещения восточных рабочих барачный"
          }
        ]
      )
    end
    interview
  end

  def self.segment_with_everything(
    timecode="00:00:02.000",
    interview=test_interview,
    tape=test_tape,
    speaker=nil,
    translations_attributes=[
      {
        locale: :ger,
        text: 'Am Anfang, also das war...',
        mainheading: 'Anfang',
        subheading: 'Morgens'
      },
      {
        locale: :eng,
        text: 'In the begining, it was...',
        mainheading: 'Beginning',
        subheading: 'In the morning'
      }
    ],
    registry_entries=[],
    annotations=[
      {
        text: 'Für die Unterbringung der Ostarbeiter errichtetes Barackenlager',
        locale: :ger
      },
      {
        text: 'Построенный для размещения восточных рабочих барачный',
        locale: :rus
      }]
  )
    segment = Segment.create!(
      interview: interview,
      tape: tape,
      timecode: timecode,
      speaking_person: speaker,
      translations_attributes: translations_attributes,
      annotations: [Annotation.new(
        translations_attributes: annotations
      )]
    )
    registry_entries.map do |entry|
      RegistryReference.create!(
        registry_entry: entry,
        workflow_state: 'checked',
        ref_object: segment,
        ref_position: 1,
        interview_id: interview.id
      )
    end
    segment
  end

  def self.test_tape(interview, number=1)
    Tape.create(interview: interview, number: number)
  end

  def self.registry_entry_with_names(project, names={de: 'Deutschland', ru: 'Герма́ния'})
    registry_entry = RegistryEntry.create(
      latitude: 52.52,
      longitude: 13.40,
      workflow_state: "public",
      list_priority: 0,
      project: project,
    )
    RegistryName.create(
      registry_entry: registry_entry,
      name_position: 1,
      registry_name_type: project.registry_name_types.first,
      translations_attributes: names.map { |locale, name| {
        locale: locale,
        descriptor: name,
      } }
    )
    RegistryHierarchy.create(
      ancestor: project.root_registry_entry,
      descendant: registry_entry,
    )
    registry_entry
  end

  def self.photo_with_translation(interview)
    photo = Photo.create(
      interview: interview,
      workflow_state: "public",
      public_id: 'cd001_33',
      photo_file_name: 'cd001_33.jpg',
      photo_content_type: 'image/jpeg',
      translations_attributes: [
        {
          locale: "de",
          caption: "Ein Haus am See",
          date: '1.5.1999',
          place: 'Berlin',
          photographer: 'Hubert',
          license: 'GPL',
        }
      ]
      #file: File.open(Rails.root.join('test', 'fixtures', 'files', 'photo.jpg')),
    )
    photo.photo.attach(io: File.open(Rails.root.join('test', 'files', 'cd001_33.jpg')), filename: 'cd001_33.jpg', content_type: 'image/jpeg')
  end

  def self.person_with_biographical_entries(project)
    entries = [
      {
        locale: :de,
        text: "15.09.1925: Geburt im Dorf Stasi, Bez. Dikanka, Gebiet Poltawa. Konstantin Wojtowitsch hat vier Geschwister"
      },
      {
        locale: :ru,
        text: "Адамец Константин Войтович родился 15.09.1925 г. в деревне Стаси Диканьского района Полтавской области. У Константина Войтовича было три брата и одна сестр"
      }
    ]
    person = Person.create(
      first_name: "Константин",
      last_name: "Адамец",
      birth_name: "Hans",
      other_first_names: "Войтович",
      alias_names: "Адамец Константин Войтович Adamez Konstantin",
      biographical_entries_attributes: [{workflow_state: 'public', translations_attributes: entries}],
      project: project,
      gender: 'male',
      locale: 'ru'
    )
    person.update(
      locale: 'de',
      first_name: 'Konstantin',
      last_name: 'Adamez',
      birth_name: 'Hans',
      other_first_names: 'Wojtowitsch',
      alias_names: 'Адамец Константин Войтович Adamez Konstantin',
      pseudonym_first_name: 'Max',
      pseudonym_last_name: 'Huber',
      description: 'Max ist ein freundlicher Mensch',
    )
    person
  end

  def self.test_contribution_type(project, attribs = {})
    attribs.reverse_merge!(
      project: project,
      code: 'interviewee',
      label: 'Interviewee'
    )

    ContributionType.create! attribs
  end

  def self.test_registry(project, attribs = {})
    attribs.reverse_merge!(
      code: 'root',
      workflow_state: 'public',
      project: project,
      registry_names: [
        RegistryName.new(
          descriptor: "#{project.shortname} registry",
          name_position: 1,
          registry_name_type: project.registry_name_types.first || project.registry_name_types.create!(
            code: 'default',
            name: 'Default',
            order_priority: 1
          )
        )
      ]
    )

    RegistryEntry.create! attribs
  end

  def self.test_interview(project, attribs = {})
    attribs.reverse_merge!(
      archive_id: "#{project.shortname}123"
    )

    attribs.reverse_merge!(
      project: project,
      media_type: 'audio',
      interview_languages: [
        InterviewLanguage.new(
          language: Language.find_by!(code: 'eng'),
          spec: 'primary'
        )
      ],
      contributions: [
        Contribution.new(
          contribution_type: ContributionType.find_by!(code: 'interviewee'),
          person: Person.find_by!(last_name: 'Rossi')
        ),
        Contribution.new(
          contribution_type: ContributionType.find_by!(code: 'interviewee'),
          person: Person.find_by!(last_name: 'Dupont')
        )
      ]
    )
    i = Interview.create! attribs

    i.update(
      tapes: [
        Tape.new(
          media_id: '45-minutes-of-silence',
          video: false
        )
      ]
    )

    MediaStream.create!(
      media_type: 'audio',
      project_id: project.id,
      path: 'http://localhost:47001/test/45-minutes-of-silence.mp3',
      resolution: '2bit'
    )

    Segment.create!(
      project: project,
      interview: i,
      tape: i.tapes.last,
      speaking_person: Person.find_by!(last_name: 'Rossi'),
      timecode: '00:17:12.000',
      text: 'My name is Mario Rossi',
      locale: :eng
    )

    i
  end

  def self.test_media
    # Create the target directory here instead of relying on the test setup
    # having run, and fail loudly if the copy does not happen.
    target_dir = Rails.root.join('public', 'test')
    FileUtils.mkdir_p(target_dir)
    FileUtils.cp(Rails.root.join('test', 'fixtures', '45-minutes-of-silence.mp3'), target_dir)
  end

  def self.grant_access(project, user, attribs = {})
    attribs.reverse_merge!(
      project: project,
      user: user,
      tos_agreement: true,
      research_intentions: 'school_project'
    )

    ws = attribs.delete :workflow_state
    up = UserProject.create! attribs
    up.update_column :workflow_state, ws

    up
  end
end
