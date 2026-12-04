# Local stack (Docker)

Self-hosted Supabase (upstream `supabase/docker`, vendored in `docker/supabase/`)
plus bajetAI additions in `docker/supabase/docker-compose.bajetai.yml`
(Mailpit for auth emails, Inngest dev server, Postgres exposed on 54322).

## First-time setup

```sh
cd docker/supabase
cp .env.example .env
sh utils/generate-keys.sh --update-env     # JWT secret, anon/service keys, passwords
```

Then edit `docker/supabase/.env`:

```
COMPOSE_FILE=docker-compose.yml:docker-compose.bajetai.yml
COMPOSE_PATH_SEPARATOR=:
SMTP_HOST=mail
SMTP_PORT=1025
ENABLE_EMAIL_AUTOCONFIRM=true
ADDITIONAL_REDIRECT_URLS=http://localhost:3000/**
```

Copy `ANON_KEY` and `SERVICE_ROLE_KEY` into the app's `.env.local` and set:

```
NEXT_PUBLIC_SUPABASE_URL=http://localhost:8000
INNGEST_DEV=1
INNGEST_BASE_URL=http://localhost:8288
```

## Run

Start only the services the app needs (realtime, edge functions and supavisor are not required):

```sh
cd docker/supabase
docker compose up -d db auth rest realtime storage imgproxy meta studio api-gw mail inngest
cd ../..
sh scripts/db-migrate.sh      # applies database/migrations/*.sql (idempotent)
pnpm dev
```

| Service        | URL                                   |
| -------------- | ------------------------------------- |
| App            | http://localhost:3000                 |
| Supabase API   | http://localhost:8000                 |
| Studio         | http://localhost:8000 (DASHBOARD_USERNAME / DASHBOARD_PASSWORD in .env) |
| Mailpit        | http://localhost:8025                 |
| Inngest        | http://localhost:8288                 |
| Postgres       | localhost:54322 (user `postgres`)     |

## Make a user an official (dashboard access)

Sign up at http://localhost:3000/signup, then:

```sh
docker exec supabase-db psql -U postgres -c "UPDATE public.profiles SET role='official' WHERE email='you@example.com';"
```

## Stop / reset

```sh
docker compose stop                     # keep data
docker compose down -v && rm -rf volumes/db/data volumes/storage/*   # wipe everything
```
