# frozen_string_literal: true

# Converts the database default, every table and every character column to
# utf8mb4 / utf8mb4_unicode_ci.
#
# 20190314130209_change_to_utf8mb4.rb converted the tables that existed back
# then, but every table added afterwards inherited whatever charset the server
# default happened to be. The result is a schema that mixes
# utf8mb3_general_ci, utf8mb4_general_ci and utf8mb4_unicode_ci, which breaks
# joins and comparisons between tables of different collations ("Illegal mix of
# collations", MySQL error 1267) and silently forbids 4-byte characters
# (emoji, rare CJK) in the utf8mb3 tables.
#
# Notes for operators:
# - The conversion rewrites every table (ALGORITHM=COPY), so on a large
#   database this takes time and roughly doubles the disk usage of the biggest
#   table while it runs. `rake db:utf8mb4:preflight` and `rake db:utf8mb4:status`
#   report problems before and after the run.
# - Foreign key checks are disabled while the ALTERs run; every table ends up
#   with the same collation, so the foreign keys are consistent afterwards.
# - The migration is idempotent: tables already using utf8mb4_unicode_ci are
#   skipped, so it can simply be re-run if it fails halfway through.
class ConvertDatabaseToUtf8mb4UnicodeCi < ActiveRecord::Migration[8.1]
  CHARSET = 'utf8mb4'
  COLLATION = 'utf8mb4_unicode_ci'

  # MySQL commits DDL implicitly, so a failure cannot be rolled back anyway.
  # Skipping the transaction keeps the failure mode obvious: nothing is
  # rolled back, and the (idempotent) migration is re-run instead.
  disable_ddl_transaction!

  def up
    with_foreign_keys_disabled do
      convert_database
      tables_to_convert.each { |table| convert_table(table) }
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration,
          'Converting back to utf8mb3 would silently drop 4-byte characters. ' \
          'Restore a database dump taken before the migration instead.'
  end

  private

  # Dedicated accessor instead of overriding Migration#connection.
  #
  # @return [ActiveRecord::ConnectionAdapters::Mysql2Adapter]
  def db_connection
    ActiveRecord::Base.connection
  end

  # Sets the default charset/collation that new tables inherit.
  #
  # @return [void]
  def convert_database
    database = db_connection.quote_table_name(db_connection.current_database)
    say_with_time "database default -> #{CHARSET}/#{COLLATION}" do
      db_connection.execute(
        "ALTER DATABASE #{database} CHARACTER SET #{CHARSET} COLLATE #{COLLATION}"
      )
    end
  end

  # Tables whose charset, table collation or any column collation still differs
  # from the target. Re-running the migration after a partial run therefore
  # only touches the tables that are left over.
  #
  # @return [Array<String>]
  def tables_to_convert
    schema = db_connection.quote(db_connection.current_database)
    collation = db_connection.quote(COLLATION)

    db_connection.select_values(<<~SQL.squish)
      SELECT DISTINCT t.table_name
      FROM information_schema.tables t
      LEFT JOIN information_schema.columns c
        ON c.table_schema = t.table_schema
       AND c.table_name = t.table_name
      WHERE t.table_schema = #{schema}
        AND t.table_type = 'BASE TABLE'
        AND (
          t.table_collation <> #{collation}
          OR (c.collation_name IS NOT NULL AND c.collation_name <> #{collation})
        )
      ORDER BY t.table_name
    SQL
  end

  # Rewrites one table, converting the table default and every character
  # column, and rebuilding the indexes that depend on them.
  #
  # @param table [String]
  # @return [void]
  def convert_table(table)
    say_with_time "#{table} -> #{CHARSET}/#{COLLATION}" do
      db_connection.execute(
        "ALTER TABLE #{db_connection.quote_table_name(table)} " \
        "CONVERT TO CHARACTER SET #{CHARSET} COLLATE #{COLLATION}"
      )
    end
  end

  # InnoDB refuses to convert a table whose columns are referenced by a foreign
  # key while the checks are enabled. All tables are converted to the same
  # collation, so turning the checks off for the duration of the run is safe.
  #
  # @return [void]
  def with_foreign_keys_disabled
    previous = db_connection.select_value('SELECT @@SESSION.foreign_key_checks').to_s
    db_connection.execute('SET SESSION foreign_key_checks = 0')
    yield
  ensure
    db_connection.execute("SET SESSION foreign_key_checks = #{previous == '0' ? 0 : 1}")
  end
end
