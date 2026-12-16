#!/bin/bash
# Rebuild the local test database from the repo's SQL scripts (01, 02, 03, 05).
# Usage: tests/reset_db.sh [DBNAME]   (needs sqlcmd and SQLCMDPASSWORD for the local sa login)
set -euo pipefail
DB="${1:-KafeRestoranDB_test}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SQ=(sqlcmd -S "${SQL_HOST:-localhost,1433}" -U "${SQL_USER:-sa}" -C -b)
"${SQ[@]}" -Q "IF DB_ID(N'$DB') IS NOT NULL BEGIN ALTER DATABASE [$DB] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [$DB]; END; CREATE DATABASE [$DB];" >/dev/null
for f in 01_ham_tablolar 02_ddl 03_dml 05_view_sp; do
  sed -e "s/KafeRestoranDB/$DB/g" "$ROOT/sql/$f.sql" | "${SQ[@]}" -d "$DB" >/dev/null
done
echo "reset OK: $DB"
