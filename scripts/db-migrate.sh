#!/usr/bin/env sh
# Apply database/migrations/*.sql in order to the dockerized Supabase Postgres.
# Applied files are recorded in public.schema_migrations, so re-runs are safe.
#
# Usage: sh scripts/db-migrate.sh   (requires the supabase-db container running)
set -eu

CONTAINER="${DB_CONTAINER:-supabase-db}"
DIR="$(cd "$(dirname "$0")/.." && pwd)/database/migrations"

psql_exec() {
  docker exec -i "$CONTAINER" psql -U supabase_admin -d postgres -v ON_ERROR_STOP=1 -q "$@"
}

psql_exec -c "CREATE TABLE IF NOT EXISTS public.schema_migrations (
  filename TEXT PRIMARY KEY, applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW());"

for f in "$DIR"/*.sql; do
  name="$(basename "$f")"
  applied="$(psql_exec -tA -c "SELECT 1 FROM public.schema_migrations WHERE filename = '$name';")"
  if [ "$applied" = "1" ]; then
    echo "skip   $name"
    continue
  fi
  echo "apply  $name"
  { cat "$f"; echo; echo "INSERT INTO public.schema_migrations (filename) VALUES ('$name');"; } \
    | psql_exec -1 -f -
done
echo "migrations up to date"
