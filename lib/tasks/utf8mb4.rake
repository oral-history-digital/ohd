# frozen_string_literal: true

# Helpers for the utf8mb4 / utf8mb4_unicode_ci migration
# (see db/migrate/20261211100000_convert_database_to_utf8mb4_unicode_ci.rb).
#
# Nothing in here changes data. The tasks only read information_schema and, for
# the duplicate check, aggregate over the affected tables.
module Utf8mb4Checker
  CHARSET = 'utf8mb4'
  COLLATION = 'utf8mb4_unicode_ci'
  # InnoDB's maximum index key length for DYNAMIC row format.
  MAX_KEY_BYTES = 3072
  # Rails creates these tables itself; they follow the server default and hold
  # no application data.
  BOOKKEEPING_TABLES = %w[ar_internal_metadata schema_migrations].freeze
  CHARACTER_TYPES = %w[char varchar tinytext text mediumtext longtext].freeze
  # information_schema reports its column names in upper case, which makes
  # result hashes unreliable; the queries below are read positionally instead.
  INDEX_COLUMNS = %w[
    table_name index_name non_unique seq_in_index column_name sub_part
    data_type character_maximum_length character_set_name
  ].freeze

  module_function

  # @return [ActiveRecord::ConnectionAdapters::Mysql2Adapter]
  def connection
    ActiveRecord::Base.connection
  end

  # @return [String] quoted current database name
  def schema
    connection.quote(connection.current_database)
  end

  # @return [String] quoted list of tables Rails creates on its own
  def bookkeeping_tables
    BOOKKEEPING_TABLES.map { |table| connection.quote(table) }.join(', ')
  end

  # Lists tables whose charset, table collation or a column collation still
  # differs from the target.
  #
  # @return [Array<Array(String, String)>] [table, table collation]
  def non_conforming_tables
    collation = connection.quote(COLLATION)
    connection.select_rows(<<~SQL.squish)
      SELECT DISTINCT t.table_name, t.table_collation
      FROM information_schema.tables t
      LEFT JOIN information_schema.columns c
        ON c.table_schema = t.table_schema
       AND c.table_name = t.table_name
      WHERE t.table_schema = #{schema}
        AND t.table_type = 'BASE TABLE'
        AND t.table_name NOT IN (#{bookkeeping_tables})
        AND (t.table_collation <> #{collation}
             OR (c.collation_name IS NOT NULL AND c.collation_name <> #{collation}))
      ORDER BY t.table_name
    SQL
  end

  # Character columns whose collation is not the target collation.
  #
  # @return [Array<Array(String, String, String)>] [table, column, collation]
  def non_conforming_columns
    connection.select_rows(<<~SQL.squish)
      SELECT table_name, column_name, collation_name
      FROM information_schema.columns
      WHERE table_schema = #{schema}
        AND table_name NOT IN (#{bookkeeping_tables})
        AND collation_name IS NOT NULL
        AND collation_name <> #{connection.quote(COLLATION)}
      ORDER BY table_name, column_name
    SQL
  end

  # Unique indexes that contain at least one character column. Converting to
  # utf8mb4_unicode_ci can make previously distinct values compare equal
  # (e.g. 'ß' and 'ss'), which would abort the ALTER TABLE with a duplicate key
  # error, so these are checked for collisions beforehand.
  #
  # @return [Array<Hash>] index descriptions
  def unique_indexes_with_text
    index_column_rows
      .group_by { |row| [row['table_name'], row['index_name']] }
      .select { |(_, index), parts| index != 'PRIMARY' && unique_index?(parts) }
      .select { |_, parts| parts.any? { |part| character_column?(part) } }
      .map { |(table, index), parts| { table: table, index: index, parts: parts } }
  end

  # @param parts [Array<Hash>] index column rows of one index
  # @return [Boolean] whether information_schema reports the index as unique
  def unique_index?(parts)
    parts.first['non_unique'].to_i.zero?
  end

  # All index columns of the current database, one row per index column.
  #
  # @return [Array<Hash>] hashes keyed like {INDEX_COLUMNS}
  def index_column_rows
    rows = connection.select_rows(<<~SQL.squish)
      SELECT s.table_name, s.index_name, s.non_unique, s.seq_in_index, s.column_name,
             s.sub_part, c.data_type, c.character_maximum_length, c.character_set_name
      FROM information_schema.statistics s
      JOIN information_schema.columns c
        ON c.table_schema = s.table_schema
       AND c.table_name = s.table_name
       AND c.column_name = s.column_name
      WHERE s.table_schema = #{schema}
      ORDER BY s.table_name, s.index_name, s.seq_in_index
    SQL

    rows.map { |row| INDEX_COLUMNS.zip(row).to_h }
  end

  # @param part [Hash] index column row
  # @return [Boolean] whether the column stores characters as text
  def character_column?(part)
    CHARACTER_TYPES.include?(part['data_type'])
  end

  # @param part [Hash] index column row
  # @return [Boolean] whether the index only covers a prefix of the column
  def prefix_column?(part)
    part['sub_part'].to_i.positive?
  end

  # Counts rows that would violate a unique index under the target collation.
  #
  # @param entry [Hash] one element of {#unique_indexes_with_text}
  # @return [Integer, nil] nil when the index cannot be checked (prefix index)
  def duplicate_count(entry)
    parts = entry[:parts]
    return nil if parts.any? { |part| prefix_column?(part) }

    columns = parts.map { |p| connection.quote_column_name(p['column_name']) }
    grouped = parts.map { |p| group_expression(p) }
    not_null = columns.map { |c| "#{c} IS NOT NULL" }.join(' AND ')

    connection.select_value(<<~SQL.squish).to_i
      SELECT COUNT(*) FROM (
        SELECT 1 FROM #{connection.quote_table_name(entry[:table])}
        WHERE #{not_null}
        GROUP BY #{grouped.join(', ')}
        HAVING COUNT(*) > 1
      ) duplicates
    SQL
  end

  # @param part [Hash] statistics column row
  # @return [String] GROUP BY expression, collation-pinned for text columns
  def group_expression(part)
    column = connection.quote_column_name(part['column_name'])
    return column unless character_column?(part)

    # COLLATE alone is rejected for columns that are still utf8mb3
    # ("COLLATION 'utf8mb4_unicode_ci' is not valid for CHARACTER SET
    # 'utf8mb3'"), so those values are converted first.
    if part['character_set_name'] == CHARSET
      "#{column} COLLATE #{COLLATION}"
    else
      "CONVERT(#{column} USING #{CHARSET}) COLLATE #{COLLATION}"
    end
  end

  # Indexes that would exceed InnoDB's key length limit once the columns are
  # stored as utf8mb4 (4 bytes per character instead of 3).
  #
  # @return [Array<Array(String, String, Integer)>] [table, index, bytes]
  def oversized_indexes
    index_column_rows
      .group_by { |row| [row['table_name'], row['index_name']] }
      .map { |(table, index), parts| [table, index, parts.sum { |part| index_bytes(part) }] }
      .select { |_, _, bytes| bytes > MAX_KEY_BYTES }
  end

  # @param part [Hash] statistics column row
  # @return [Integer] approximate key length in bytes as utf8mb4
  def index_bytes(part)
    length = (part['sub_part'] || part['character_maximum_length']).to_i
    case part['data_type']
    when 'char', 'varchar' then length * 4
    when 'tinytext', 'text', 'mediumtext', 'longtext' then [length, 768].max
    else 8
    end
  end
end

namespace :db do
  namespace :utf8mb4 do
    desc 'Report tables and columns that are not utf8mb4 / utf8mb4_unicode_ci'
    task status: :environment do
      tables = Utf8mb4Checker.non_conforming_tables

      if tables.empty?
        puts "All tables use #{Utf8mb4Checker::COLLATION}."
      else
        puts "#{tables.size} table(s) not using #{Utf8mb4Checker::COLLATION}:"
        tables.each { |table, collation| puts format('  %-40s %s', table, collation) }
      end

      columns = Utf8mb4Checker.non_conforming_columns
      unless columns.empty?
        puts "\n#{columns.size} column(s) not using #{Utf8mb4Checker::COLLATION}:"
        columns.each { |table, column, collation| puts format('  %-30s %-30s %s', table, column, collation) }
      end

      exit(1) unless tables.empty? && columns.empty?
    end

    desc 'Check unique indexes and key lengths before converting to utf8mb4'
    task preflight: :environment do
      problems = 0

      Utf8mb4Checker.unique_indexes_with_text.each do |entry|
        duplicates = Utf8mb4Checker.duplicate_count(entry)
        label = "#{entry[:table]}.#{entry[:index]}"

        if duplicates.nil?
          puts "SKIP   #{label} (prefix index, check manually)"
        elsif duplicates.positive?
          problems += 1
          puts "COLLIDE #{label}: #{duplicates} duplicate row(s) under #{Utf8mb4Checker::COLLATION}"
        end
      end

      Utf8mb4Checker.oversized_indexes.each do |table, index, bytes|
        problems += 1
        puts "TOO LONG #{table}.#{index}: #{bytes} bytes (limit #{Utf8mb4Checker::MAX_KEY_BYTES})"
      end

      if problems.zero?
        puts "No collisions and no oversized indexes found. Safe to run the migration."
      else
        puts "\n#{problems} problem(s) found. Resolve them before running the migration."
        exit(1)
      end
    end
  end
end
