require "test_helper"
require "securerandom"

class ReadBulkRegistryEntriesFileJobTest < ActiveJob::TestCase

  test "should enqueue job" do
    user = User.find_by email: 'alice@example.com'
    assert_enqueued_with(job: ReadBulkRegistryEntriesFileJob) do
      ReadBulkRegistryEntriesFileJob.perform_later({
        file_path: 'test_file_path',
        user: user,
        project: project,
        locale: 'en'
      })
    end
  end

  test "should read file and create registry entries" do
    file_path = Rails.root.join('test/files/test_registry_entries.csv')
    oma = RegistryEntry.create_with_parent_and_names(project, project.root_registry_entry.id, "en::oma", code: 'oma')
    opa = RegistryEntry.create_with_parent_and_names(project, project.root_registry_entry.id, "en::opa", code: 'opa')
    locale = 'en'

    assert_difference 'RegistryEntry.count', 4 do
      ReadBulkRegistryEntriesFileJob.new.perform({
        file_path: file_path,
        project: project,
        locale: locale
      })
    end

    oma = RegistryEntry.joins(registry_names: :translations).find_by "registry_name_translations.descriptor": 'oma'
    opa = RegistryEntry.joins(registry_names: :translations).find_by "registry_name_translations.descriptor": 'opa'
    papa = RegistryEntry.joins(registry_names: :translations).find_by "registry_name_translations.descriptor": 'papa'
    mama = RegistryEntry.joins(registry_names: :translations).find_by "registry_name_translations.descriptor": 'mama'
    tante = RegistryEntry.joins(registry_names: :translations).find_by "registry_name_translations.descriptor": 'tante maria'

    assert_not_nil papa
    assert_not_nil mama
    assert_equal 'erzählt viel', papa.notes
    assert_equal 'schimpft', mama.notes
    assert_equal "42", tante.gnd_id
    assert_equal "43", tante.osm_id
    assert_equal "44", tante.wikidata_id
    assert_equal "45", tante.geonames_id
    assert_equal "46", tante.factgrid_id
    assert_includes oma.children, papa
    assert_equal 0, tante.registry_references.count
  end

  test "should create interview references from the linked interviews column" do
    file_path = Rails.root.join('test/files/test_registry_entries_with_references.csv')
    interview_location = reference_type(project, 'interview_location', 'Interview')
    birth_location = reference_type(project, 'birth_location', 'Person')
    reference_type(project, 'ohne_metadata')
    first_interview = create_interview('test042')
    second_interview = create_interview('test043')

    assert_difference 'RegistryEntry.count', 2 do
      assert_difference 'RegistryReference.count', 3 do
        ReadBulkRegistryEntriesFileJob.new.perform({
          file_path: file_path,
          project: project,
          locale: 'en'
        })
      end
    end

    onkel = find_entry('onkel alfred')
    tante = find_entry('tante maria')
    assert_not_nil onkel
    assert_not_nil tante

    first_reference = onkel.registry_references.find_by(archive_id: 'test042')
    assert_not_nil first_reference
    assert_equal interview_location, first_reference.registry_reference_type
    assert_equal 'Interview', first_reference.ref_object_type
    assert_equal first_interview.id, first_reference.ref_object_id
    assert_equal first_interview.id, first_reference.interview_id
    assert_equal 'checked', first_reference.workflow_state
    assert_equal 0, first_reference.ref_position

    # a person reference points to the interviewee of the referenced interview
    second_reference = onkel.registry_references.find_by(archive_id: 'test043')
    assert_not_nil second_reference
    assert_equal birth_location, second_reference.registry_reference_type
    assert_equal 'Person', second_reference.ref_object_type
    assert_equal second_interview.interviewee.id, second_reference.ref_object_id
    assert_equal second_interview.id, second_reference.interview_id

    # unknown codes and reference types without metadata field are ignored
    assert_equal 2, onkel.registry_references.count
    assert_equal 1, tante.registry_references.count
    tante_reference = tante.registry_references.first
    assert_equal interview_location, tante_reference.registry_reference_type
    assert_equal 'Interview', tante_reference.ref_object_type
    assert_equal first_interview.id, tante_reference.ref_object_id
    assert_equal first_interview.id, tante_reference.interview_id
  end

  test "should attach references to an existing entry imported by id" do
    reference_type(project, 'interview_location', 'Interview')
    interview = create_interview('test042')
    entry = RegistryEntry.create_with_parent_and_names(
      project, project.root_registry_entry.id, "en::onkel alfred", code: 'onkel_alfred'
    )
    file_path = write_entry_file(
      name: entry.descriptor,
      id: entry.id,
      linked_interviews: "test042:interview_location"
    )

    assert_difference 'RegistryReference.count', 1 do
      ReadBulkRegistryEntriesFileJob.new.perform({
        file_path: file_path,
        project: project,
        locale: 'en'
      })
    end

    reference = entry.reload.registry_references.first
    assert_equal 'Interview', reference.ref_object_type
    assert_equal interview.id, reference.ref_object_id
    assert_equal interview.id, reference.interview_id
    assert_equal 'test042', reference.archive_id
    assert_equal 'checked', reference.workflow_state
  ensure
    File.delete(file_path) if file_path && File.exist?(file_path)
  end

  # Project the fixtures and reference types are written to.
  #
  # @return [Project]
  def project
    @project ||= Project.find_by!(shortname: 'test')
  end

  private

  # Creates a minimal interview that registry references can point to.
  #
  # @param archive_id [String] archive id matching the project's archive id format
  # @return [Interview]
  def create_interview(archive_id)
    Interview.create!(
      project: project,
      archive_id: archive_id,
      media_type: 'audio',
      interview_languages: [
        InterviewLanguage.new(language: Language.find_by!(code: 'eng'), spec: 'primary')
      ],
      contributions: [
        Contribution.new(
          contribution_type: ContributionType.find_by!(code: 'interviewee'),
          person: Person.find_by!(last_name: 'Rossi')
        )
      ]
    )
  end

  # Writes a tab separated registry entries file with a single data row.
  #
  # @param attributes [Hash{Symbol => Object}] column values for the row
  # @return [String] path of the written file
  def write_entry_file(attributes)
    headers = %w[parent_name parent_id name id description latitude longitude
                 gnd_id osm_id wikidata_id geonames_id factgrid_id linked_interviews]
    value = ->(v) { v.to_s.gsub(/[\t\r\n]/, ' ') }
    rows = [headers.map(&:to_s), attributes.values_at(*headers.map(&:to_sym)).map(&value)]
    path = Rails.root.join('tmp', "registry_entries_#{SecureRandom.hex(4)}.csv")
    File.write(path, rows.map { |row| row.join("\t") }.join("\n") + "\n")
    path
  end

  # Ensures the project has a reference type with the given code and, when
  # given, a metadata field for the given ref_object_type.
  #
  # @param project [Project] project owning the reference type
  # @param code [String] registry_reference_type code used in the csv
  # @param ref_object_type [String, nil] ref_object_type of the metadata field
  # @return [RegistryReferenceType]
  def reference_type(project, code, ref_object_type = nil)
    type = project.registry_reference_types.find_or_create_by!(code: code) do |rrt|
      rrt.name = code
      rrt.registry_entry = project.root_registry_entry
      rrt.use_in_transcript = false
    end
    if ref_object_type && type.metadata_field.nil?
      MetadataField.create!(
        project: project,
        registry_reference_type: type,
        ref_object_type: ref_object_type,
        source: 'RegistryReferenceType'
      )
    end
    type
  end

  # Finds a registry entry by the descriptor of its first name.
  #
  # @param descriptor [String] translated registry name
  # @return [RegistryEntry, nil]
  def find_entry(descriptor)
    RegistryEntry.joins(registry_names: :translations)
      .find_by("registry_name_translations.descriptor": descriptor)
  end
end
