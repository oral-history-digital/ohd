require 'test_helper'
require 'minitest/mock'

# Covers manual speaker designations and the non-persisted initials fallback.
class ContributionTest < ActiveSupport::TestCase
  setup do
    @interview = Project.find_by!(shortname: 'test').interviews.first
    @contribution = @interview.contributions.first
  end

  test 'blank designations use current initials without storing the fallback' do
    [nil, '', '  '].each do |blank|
      @contribution.update!(speaker_designation: blank)
      assert_equal @contribution.person.initials, @contribution.speaker_designation
      assert_equal blank, @contribution.reload[:speaker_designation]
    end
    @contribution.person.stub(:initials, 'NEW') do
      assert_equal 'NEW', @contribution.speaker_designation
    end
  end

  test 'manual designations take precedence over initials' do
    @contribution.update!(speaker_designation: 'CUSTOM')
    assert_equal 'CUSTOM', @contribution.reload.speaker_designation
  end

  test 'CSV and edit-table exports use initials when a designation is blank' do
    @contribution.update!(speaker_designation: nil)
    tape = @interview.tapes.first
    segment = tape.segments.first
    segment.update!(speaker_id: @contribution.person_id)
    initials = @contribution.person.initials
    assert initials.present?

    csv = CSV.parse(@interview.to_csv('eng', tape.number), **CSV_OPTIONS.merge(headers: true))
    assert_equal initials, csv.find { |row| row[0] == segment.timecode }[1]
    assert_equal initials, @interview.contributions_hash[@contribution.person_id]
    table = CSV.parse(EditTableExport.new(@interview.archive_id, :de).process, **CSV_OPTIONS.merge(headers: true))
    assert_equal initials, table.find { |row| row[0].to_i == tape.number && row[1] == segment.timecode }[2]
    assert_nil @contribution.reload[:speaker_designation]
  end
end
