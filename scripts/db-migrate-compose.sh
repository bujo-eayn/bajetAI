#!/bin/sh
# Idempotently apply app migrations in the private Supabase Compose network.
set -eu

export PGPASSWORD="${POSTGRES_PASSWORD:?POSTGRES_PASSWORD is required}"
host="${POSTGRES_HOST:-db}"
port="${POSTGRES_PORT:-5432}"
user="${MIGRATION_DB_USER:-supabase_admin}"
database="${POSTGRES_DB:-postgres}"

until pg_isready -h "$host" -p "$port" -U "$user" -d "$database"; do
  echo 'Waiting for Supabase Postgres...'
  sleep 2
done

psql -h "$host" -p "$port" -U "$user" -d "$database" -v ON_ERROR_STOP=1 \
  -c 'CREATE TABLE IF NOT EXISTS public.schema_migrations (filename TEXT PRIMARY KEY, applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW());'

for migration in /migrations/*.sql; do
  filename=$(basename "$migration")
  applied=$(psql -h "$host" -p "$port" -U "$user" -d "$database" -tA \
    -c "SELECT 1 FROM public.schema_migrations WHERE filename = '$filename';")
  if [ "$applied" = 1 ]; then
    echo "skip   $filename"
    continue
  fi

  echo "apply  $filename"
  { cat "$migration"; printf '\nINSERT INTO public.schema_migrations (filename) VALUES (\047%s\047);\n' "$filename"; } \
    | psql -h "$host" -p "$port" -U "$user" -d "$database" -v ON_ERROR_STOP=1 -1 -f -
done

echo 'migrations up to date'
touch /tmp/migrations-ready
# Keep this Compose service healthy after the one-time migration run.
exec tail -f /dev/null
