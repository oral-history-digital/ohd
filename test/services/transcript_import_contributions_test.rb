require 'test_helper'

# Covers temporary mapping isolation from saved interview contributions.
class TranscriptImportContributionsTest < ActiveSupport::TestCase
  test 'upload labels change neither saved nor loaded contribution values' do
    interview = Project.find_by!(shortname: 'test').interviews.first
    contribution = interview.contributions.first
    contribution.update!(speaker_designation: 'FT')
    resolved = TranscriptImportContributions.resolve(interview,
                                                     '0' => { id: contribution.id, speaker_designation: 'speaker_00' })

    mapped = resolved.find { |record| record.id == contribution.id }
    assert_equal 'speaker_00', mapped.speaker_designation
    assert_equal contribution.person_id, mapped.person_id
    assert_equal 'FT', interview.contributions.detect { |record| record.id == contribution.id }.speaker_designation
    assert_equal 'FT', contribution.reload.speaker_designation
  end

  test 'people absent from the form keep their saved designation or calculated initials' do
    interview = Project.find_by!(shortname: 'test').interviews.first
    contribution = interview.contributions.first
    [nil, 'MANUAL'].each do |stored|
      contribution.update!(speaker_designation: stored)
      [nil, {}, { '0' => { id: contribution.id } }].each do |attributes|
        resolved = TranscriptImportContributions.resolve(interview, attributes)
        assert_equal stored || contribution.person.initials,
                     resolved.find { |record| record.id == contribution.id }.speaker_designation
      end
    end
  end

  test '"Choose…" leaves the person unmapped without changing saved designations' do
    interview = Project.find_by!(shortname: 'test').interviews.first
    contribution = interview.contributions.first
    contribution.update!(speaker_designation: 'MANUAL')
    [nil, '', '  '].each do |blank|
      resolved = TranscriptImportContributions.resolve(interview,
                                                       '0' => { id: contribution.id, speaker_designation: blank })
      refute_includes resolved.map(&:person_id), contribution.person_id
      assert_equal 'MANUAL', contribution.reload.speaker_designation
    end
  end

  test 'submitted mappings replace defaults from other roles of the same person' do
    interview = Project.find_by!(shortname: 'test').interviews.first
    contribution = interview.contributions.first
    other_type = interview.project.contribution_types.create!(code: 'mapping_test_role')
    sibling = interview.contributions.create!(person: contribution.person,
                                              contribution_type: other_type, speaker_designation: 'OTHER_ROLE')
    resolved = TranscriptImportContributions.resolve(interview,
                                                     '0' => { id: contribution.id, speaker_designation: '' })
    refute_includes resolved.map(&:person_id), contribution.person_id

    resolved = TranscriptImportContributions.resolve(interview,
                                                     '0' => { id: contribution.id, speaker_designation: 'FILE_LABEL' })
    assert_equal ['FILE_LABEL'], resolved.select { |record|
      record.person_id == contribution.person_id
    }.map(&:speaker_designation)
    assert_equal 'OTHER_ROLE', sibling.reload.speaker_designation
  end

  test 'rejects mappings to contributions outside the destination interview' do
    interview = Project.find_by!(shortname: 'test').interviews.first
    foreign_project = DataHelper.project_with_contribution_types_and_metadata_fields
    foreign = DataHelper.interview_with_everything(foreign_project, 1, true).contributions.first
    original = foreign.speaker_designation
    assert_raises(ActiveRecord::RecordNotFound) do
      TranscriptImportContributions.resolve(interview,
                                            '0' => { id: foreign.id, speaker_designation: 'speaker_00' })
    end
    assert_equal original, foreign.reload.speaker_designation
  end
end
