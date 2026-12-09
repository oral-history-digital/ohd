require 'test_helper'
require 'minitest/mock'
require Rails.root.join('db/migrate/20261209130000_expand_segment_duration_precision')

# Verifies that shrinking duration storage cannot silently discard imported precision or range.
class ExpandSegmentDurationPrecisionTest < ActiveSupport::TestCase
  test 'rollback refuses stored values that exceed the old range or precision' do
    segment = Segment.first!
    migration = ExpandSegmentDurationPrecision.new
    migration.stub(:change_column, ->(*) { flunk 'Rollback must not narrow incompatible durations' }) do
      [1000, BigDecimal('1.234')].each do |duration|
        segment.update!(duration: duration)
        assert_raises(ActiveRecord::IrreversibleMigration) { migration.down }
      end
    end
  end
end
