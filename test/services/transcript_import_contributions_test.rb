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
