# Database charset migration: utf8mb4 / utf8mb4_unicode_ci

The database has to use `utf8mb4` with the `utf8mb4_unicode_ci` collation in
every table. The schema accumulated three different collations over time:

| collation            | origin                                                     |
| -------------------- | ---------------------------------------------------------- |
| `utf8mb3_general_ci` | tables created before/after the 2019 conversion, on servers with a `utf8` default |
| `utf8mb4_general_ci` | tables created with an explicit `utf8mb4` charset but without a collation (MariaDB's default for `utf8mb4`) |
| `utf8mb4_unicode_ci` | tables created explicitly with the target collation         |

Consequences of the mix:

- Comparing or joining two character columns of different collations fails with
  `Illegal mix of collations ... for operation '='` (MySQL error 1267).
- The `utf8mb3` tables cannot store 4-byte characters (emoji, some CJK and
  historic scripts); inserts either fail or are silently truncated depending on
  the SQL mode.

The migration is
`db/migrate/20261211100000_convert_database_to_utf8mb4_unicode_ci.rb`.

## What the migration does

1. `ALTER DATABASE ... CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`, so new
   tables inherit the right default.
2. `ALTER TABLE ... CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`
   for every table whose charset, table collation or column collation is not the
   target, which also rebuilds the affected indexes.
3. Foreign key checks are disabled while the conversion runs (InnoDB refuses to
   convert a table referenced by a foreign key otherwise); all tables end up with
   the same collation, so the constraints are consistent afterwards.

The migration is idempotent: tables that already use the target collation are
skipped, so after a failure it can simply be re-run.

## Prerequisites

- A backup (`mysqldump` or a volume snapshot) taken immediately before the run.
  The conversion is one-way; `rake db:migrate:redo` / `down` will refuse.
- A maintenance window. `ALTER TABLE ... CONVERT TO CHARACTER SET` rewrites every
  table (`ALGORITHM=COPY`), so table size determines runtime and the server needs
  free disk space roughly equal to the largest table.
- The database user needs `ALTER` on the database and on all tables.
- Staging should use a copy of production data: the preflight checks below only
  mean something against real data.

## Pre-flight (read-only)

```sh
bin/rails db:utf8mb4:status      # what is not converted yet
bin/rails db:utf8mb4:preflight   # duplicate and key-length checks
```

`db:utf8mb4:status` lists the tables and columns that differ from the target
collation and exits non-zero when there are any.

`db:utf8mb4:preflight` checks the two things that can make an `ALTER TABLE` fail:

- **Unique index collisions.** `utf8mb4_unicode_ci` treats some strings as equal
  that `utf8mb4_general_ci`/`utf8mb3_general_ci` treat as different, most
  notably `ß` = `ss`. If a unique index contains such values, the conversion
  aborts with a duplicate key error. Every unique index with character columns is
  grouped under the target collation and reported.
  Prefix indexes (`INDEX (col(191))`) cannot be checked this way and are skipped
  with a `SKIP` line; compare those columns manually if you changed their
  contents outside the application.
- **Key length.** utf8mb4 needs up to 4 bytes per character. Indexes that would
  exceed InnoDB's 3072 byte limit are reported; convert them to prefix indexes
  first.

`db:utf8mb4:status` only reads `information_schema` and is instant. On a ~6 GB
database `db:utf8mb4:preflight` takes a few minutes, because the duplicate check
has to scan the affected tables once per unique index.

## Running it

```sh
bin/rails db:migrate
```

Migrations are not run automatically when the container starts (`CMD` is Puma),
so in a deployed instance this is an explicit step, run inside the maintenance
window:

```sh
# Kamal deployment
bin/kamal app exec --primary -d "$DESTINATION" --version "$IMAGE_TAG" "bin/rails db:migrate"

# Compose deployment
docker compose -f docker-compose.yml exec app bundle exec rails db:migrate
```

For large databases it is worth watching the progress output (`db:utf8mb4:status`
shows the remaining tables in a second session) and keeping the Rails process
alive until it finishes; the migration prints one line per converted table.

## Verification

```sh
bin/rails db:utf8mb4:status   # must print "All tables use utf8mb4_unicode_ci."
```

Additionally, the test `test/migrations/database_charset_test.rb` asserts that no
application table and no character column uses another collation. It fails on a
database that has not been migrated and on any new migration that creates a
table with a different charset.

Data-level spot checks:

```sql
SELECT @@character_set_database, @@collation_database;
SELECT table_name, table_collation FROM information_schema.tables
 WHERE table_schema = DATABASE() AND table_collation <> 'utf8mb4_unicode_ci';
-- must be empty; ar_internal_metadata and schema_migrations follow the server
-- default and are irrelevant

-- 4-byte characters must survive a round trip now
CREATE TEMPORARY TABLE emoji_check (v varchar(10)) DEFAULT CHARSET=utf8mb4;
INSERT INTO emoji_check VALUES ('😀');
SELECT CHAR_LENGTH(v) FROM emoji_check;  -- 1
```

## Expected side effects

- Sorting changes slightly. `utf8mb4_unicode_ci` implements full Unicode rules,
  so for example `ß` sorts as `ss` and some accented characters order
  differently than under `_general_ci`. Queries that hard-coded a collation had
  to be updated (see `RegistryEntry.ordered_by_name`).
- Comparisons stay case- and accent-insensitive, so login and uniqueness
  behaviour for existing identifiers does not change.
- No Solr reindex is required: the search index stores its own copy of the data.

## Rollback

There is none at the database level. Converting back to `utf8mb3` would drop
4-byte characters, so the migration raises `ActiveRecord::IrreversibleMigration`.
To go back, restore the dump taken before the migration.

## New databases

- `config/database.yml` and `.devcontainer/config/database.yml` already request
  `encoding: utf8mb4` / `collation: utf8mb4_unicode_ci`, which Rails uses when it
  creates a database.
- `db/schema.rb` carries an explicit `charset`/`collation` for every table, so
  `bin/rails db:schema:load` produces the target collation regardless of the
  server default.
- `docker/db/conf.d/00-utf8mb4.cnf` sets the server default for the bundled
  MariaDB instance, and `docker/db/init/10-init-test-db.sh` creates the test
  database with the target collation.
- Databases created by hand outside this repository need
  `CREATE DATABASE ... CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`.
