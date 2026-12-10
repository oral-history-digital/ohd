require "test_helper"
require "csv"

class RegistryEntriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    host! "test.portal.oral-history.localhost:47001"
  end

  test "global tree uses the configured umbrella project" do
    current_project = Project.find_by!(shortname: "test")
    ohd_project = Project.find_by!(shortname: "ohd")
    umbrella_project = DataHelper.test_project(
      shortname: "umb#{SecureRandom.hex(2)}a"
    )
    InstanceSetting.current.update!(umbrella_project: umbrella_project)
    portal_uri = URI.parse(OHD_DOMAIN)
    host! "#{portal_uri.host}:#{portal_uri.port}"
    access_token = Doorkeeper::AccessToken.create!(
      resource_owner_id: User.find_by!(email: "alice@example.com").id
    ).token

    get "/#{current_project.shortname}/en/global_registry_entry_tree.json",
      params: { access_token: access_token }

    assert_response :success
    entry_ids = JSON.parse(response.body).map { |entry| entry["id"] }
    assert_includes entry_ids, umbrella_project.root_registry_entry.id
    assert_not_includes entry_ids, ohd_project.root_registry_entry.id
  end

  test "csv export lists interview references with their reference type code" do
    project = Project.find_by!(shortname: "test")
    login_as User.find_by!(email: "alice@example.com")

    interview_location = reference_type(project, "interview_location")
    birth_location = reference_type(project, "birth_location")
    first_interview = create_interview(project, "test042")
    second_interview = create_interview(project, "test043")
    person = Person.find_by!(last_name: "Rossi")

    entry = create_entry(project, "Hamburg")
    RegistryReference.create!(
      interview: first_interview,
      ref_object: first_interview,
      registry_entry: entry,
      registry_reference_type: interview_location,
      workflow_state: "checked",
      ref_position: 0
    )
    RegistryReference.create!(
      interview: second_interview,
      ref_object: second_interview,
      registry_entry: entry,
      registry_reference_type: interview_location,
      workflow_state: "checked",
      ref_position: 0
    )
    # references to other objects are not part of the export contract
    RegistryReference.create!(
      interview: first_interview,
      ref_object: person,
      registry_entry: entry,
      registry_reference_type: birth_location,
      workflow_state: "checked",
      ref_position: 0
    )
    # references without a type can not be re-imported, so they are skipped
    RegistryReference.create!(
      interview: first_interview,
      ref_object: first_interview,
      registry_entry: entry,
      registry_reference_type: nil,
      workflow_state: "checked",
      ref_position: 0
    )
    entry_without_references = create_entry(project, "Bremen")

    Rails.cache.clear
    get "/#{project.shortname}/en/registry_entries.csv", params: { lang: "en" }

    assert_response :success
    rows = CSV.parse(response.body, col_sep: "\t", liberal_parsing: true)
    assert_equal 13, rows.first.length

    row = rows.find { |r| r[3].to_i == entry.id }
    assert_not_nil row
    assert_equal "Hamburg", row[2]
    assert_equal ["test042:interview_location", "test043:interview_location"],
      row.last.split("#")

    empty_row = rows.find { |r| r[3].to_i == entry_without_references.id }
    assert_not_nil empty_row
    assert_equal "", empty_row.last.to_s
  end

  test "csv export redirects users without registry entry permission" do
    project = Project.find_by!(shortname: "test")
    login_as User.find_by!(email: "john@example.com")

    Rails.cache.clear
    get "/#{project.shortname}/en/registry_entries.csv", params: { lang: "en" }

    assert_response :redirect
  end

  private

  # Creates a registry entry below the project's root entry.
  #
  # @param project [Project] project owning the entry
  # @param name [String] english descriptor of the entry
  # @return [RegistryEntry]
  def create_entry(project, name)
    RegistryEntry.create_with_parent_and_names(
      project, project.root_registry_entry.id, "en::#{name}",
      code: name.downcase.gsub(/\s+/, "_")
    )
  end

  # Creates a minimal interview that registry references can point to.
  #
  # @param project [Project] project owning the interview
  # @param archive_id [String] archive id matching the project's archive id format
  # @return [Interview]
  def create_interview(project, archive_id)
    Interview.create!(
      project: project,
      archive_id: archive_id,
      media_type: "audio",
      interview_languages: [
        InterviewLanguage.new(language: Language.find_by!(code: "eng"), spec: "primary")
      ],
      contributions: [
        Contribution.new(
          contribution_type: ContributionType.find_by!(code: "interviewee"),
          person: Person.find_by!(last_name: "Rossi")
        )
      ]
    )
  end

  # Ensures the project has a registry reference type with the given code.
  #
  # @param project [Project] project owning the reference type
  # @param code [String] registry_reference_type code
  # @return [RegistryReferenceType]
  def reference_type(project, code)
    project.registry_reference_types.find_or_create_by!(code: code) do |type|
      type.name = code
      type.registry_entry = project.root_registry_entry
      type.use_in_transcript = false
    end
  end
end
