# frozen_string_literal: true

# Stores segment durations up to 99,999.999 seconds with millisecond precision.
class ExpandSegmentDurationPrecision < ActiveRecord::Migration[8.1]
  # Widens the existing duration column without changing its nullability.
  # @return [void]
  def up
    change_column :segments, :duration, :decimal, precision: 8, scale: 3
  end

  # Restores the old column only when every stored duration can be represented exactly.
  # @return [void]
  # @raise [ActiveRecord::IrreversibleMigration] If rollback would truncate or round stored durations
  def down
    incompatible = connection.select_value(<<~SQL)
      SELECT 1 FROM segments
      WHERE duration > 999.99 OR duration < -999.99 OR duration <> ROUND(duration, 2)
      LIMIT 1
    SQL
    if incompatible
      raise ActiveRecord::IrreversibleMigration, 'Segment durations cannot fit in DECIMAL(5,2) without losing data'
    end

    change_column :segments, :duration, :decimal, precision: 5, scale: 2
  end
end
