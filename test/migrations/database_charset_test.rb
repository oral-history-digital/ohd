require 'test_helper'

# Guards the charset/collation invariant established by
# db/migrate/20261211100000_convert_database_to_utf8mb4_unicode_ci.rb.
#
# The schema used to mix utf8mb3_general_ci, utf8mb4_general_ci and
# utf8mb4_unicode_ci, which breaks joins between tables of different
# collations ("Illegal mix of collations") and rejects 4-byte characters.
class DatabaseCharsetTest < ActiveSupport::TestCase
  TARGET_COLLATION = 'utf8mb4_unicode_ci'

  # Rails creates these tables itself and they follow the server default; they
  # hold no application data.
  RAILS_OWNED_TABLES = %w[ar_internal_metadata schema_migrations].freeze

  setup do
    @connection = ActiveRecord::Base.connection
  end

  test 'all application tables use utf8mb4_unicode_ci' do
    offenders = @connection.select_rows(<<~SQL.squish)
      SELECT table_name, table_collation
      FROM information_schema.tables
      WHERE table_schema = DATABASE()
        AND table_type = 'BASE TABLE'
        AND table_name NOT IN (#{quoted_rails_owned_tables})
        AND table_collation <> #{@connection.quote(TARGET_COLLATION)}
      ORDER BY table_name
    SQL

    assert_empty offenders, "Tables not using #{TARGET_COLLATION}: #{offenders.inspect}"
  end

  test 'all character columns use utf8mb4_unicode_ci' do
    offenders = @connection.select_rows(<<~SQL.squish)
      SELECT table_name, column_name, collation_name
      FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name NOT IN (#{quoted_rails_owned_tables})
        AND collation_name IS NOT NULL
        AND collation_name <> #{@connection.quote(TARGET_COLLATION)}
      ORDER BY table_name, column_name
    SQL

    assert_empty offenders, "Columns not using #{TARGET_COLLATION}: #{offenders.inspect}"
  end

  private

  # @return [String] comma separated, quoted list for an IN clause
  def quoted_rails_owned_tables
    RAILS_OWNED_TABLES.map { |table| @connection.quote(table) }.join(', ')
  end
end
