# bajetAI production rollout on Collify / Coolify

This is a runbook for a dedicated deployment. **It does not authorize or make
any server changes. Get the owner's explicit approval before creating or
changing any Coolify resource, DNS record, server file, Docker network/volume,
or deployment.** The intended app endpoint is
`https://ushirikihub.ilabafrica-datascience.org` on `158.220.86.215`.

## Proposed resource layout

Use two uniquely named, isolated Coolify Compose resources:

1. `bajetai-data`: self-hosted Supabase from
   [`docker/supabase/docker-compose.production.yml`](./docker/supabase/docker-compose.production.yml).
   Set Coolify's Compose base directory to the repository root and select
   `docker/supabase/docker-compose.production.yml`. This includes a private,
   idempotent migration service. Route only service `api-gw`, internal port
   `8000`, to `https://data.ushirikihub.ilabafrica-datascience.org`.
2. `bajetai-app`: the app and its self-hosted Inngest server from
   [`docker-compose.app-production.yml`](./docker-compose.app-production.yml).
   Route only service `app`, internal port `3000`, to
   `https://ushirikihub.ilabafrica-datascience.org`.

Both resources should use Coolify's per-resource private network. Database,
Studio, Supavisor, Inngest dashboard/API, and all other internal service ports
must stay private (no Compose `ports:` host mappings and no public domains).
The Supabase production Compose copy has no fixed `container_name` or static
Compose project name, and database/document storage use named Compose volumes.
Do not deploy the local-development Compose overrides to Collify.

The API hostname is necessary because this app initializes Supabase directly in
the browser; the app's own hostname alone cannot privately serve browser
authentication and storage requests. Add DNS
`data.ushirikihub.ilabafrica-datascience.org A 158.220.86.215` before the
Supabase resource is exposed. Wait for DNS and TLS to be ready before testing
auth links.

## Build and application variables

The root [`Dockerfile`](./Dockerfile) creates a standalone Next.js production
image. In Coolify, build from the repository root with
`docker-compose.app-production.yml`. Configure these variables on `bajetai-app`:

- Build-time and runtime: `NEXT_PUBLIC_SUPABASE_URL=https://data.ushirikihub.ilabafrica-datascience.org`
- Build-time and runtime: `NEXT_PUBLIC_SUPABASE_ANON_KEY` (the Supabase anon key)
- Runtime only: `SUPABASE_SERVICE_ROLE_KEY` (secret; never use a `NEXT_PUBLIC_` name)
- Runtime: `NEXT_PUBLIC_APP_URL=https://ushirikihub.ilabafrica-datascience.org`
- Runtime secret: `OPENAI_API_KEY`
- Runtime secrets: `INNGEST_EVENT_KEY`, `INNGEST_SIGNING_KEY` (same pair on app and Inngest)

Compose requires these values and fails rather than silently starting with blank
keys. The anon key and Supabase URL are browser-visible by design; the service
role, AI key, database credentials, JWT keys, SMTP password, and Inngest signing
key are not. Enter secrets in the appropriate Coolify resource environment, not
in Git or the local-only run plan. Rebuild the app after changing either
`NEXT_PUBLIC_*` build argument.

## Self-hosted Supabase variables

Use [`docker/supabase/.env.production.example`](./docker/supabase/.env.production.example)
as a checklist only. It contains placeholders, not production secrets. Create
all values from the current Supabase self-hosting secret/key generator and set
them in `bajetai-data`'s Coolify environment. Required endpoint values:

- `SUPABASE_PUBLIC_URL=https://data.ushirikihub.ilabafrica-datascience.org`
- `API_EXTERNAL_URL=https://data.ushirikihub.ilabafrica-datascience.org/auth/v1`
- `SITE_URL=https://ushirikihub.ilabafrica-datascience.org`
- `ADDITIONAL_REDIRECT_URLS=https://ushirikihub.ilabafrica-datascience.org/**`
- A unique strong `POSTGRES_PASSWORD`, `JWT_SECRET`, `DASHBOARD_PASSWORD`,
  `SECRET_KEY_BASE`, `REALTIME_DB_ENC_KEY`, `VAULT_ENC_KEY`, and
  `PG_META_CRYPTO_KEY`; corresponding `ANON_KEY` and `SERVICE_ROLE_KEY` must
  be generated from the JWT secret.
- `SMTP_HOST=smtp.gmail.com`, `SMTP_PORT=587`,
  `SMTP_USER=datascience@strathmore.edu`, and
  `SMTP_ADMIN_EMAIL=datascience@strathmore.edu`; sender name is `bajetAI`.
- `SMTP_PASS` must be a Google App Password, stored only as a Coolify secret.
  Gmail SMTP requires authentication and supports TLS/STARTTLS on port 587;
  Workspace administrators may restrict this method. Auth magic links and
  public commenting depend on email delivery; don't launch with Mailpit/fake
  SMTP values. See [Google's SMTP settings](https://support.google.com/mail/answer/7104828)
  and [App Password guidance](https://support.google.com/accounts/answer/185833).

Review other required variables in the example against the upstream Compose
file and configure non-secret values in Coolify as needed. Keep phone signup
disabled unless a real phone provider is configured. Do not expose Studio or
Supavisor publicly.

## Background jobs

`bajetai-app` runs a single-node self-hosted Inngest server and the Next app on
the same private Compose network. Its `/data` mount is a named persistent
volume; port `8288` is private. Keep the server version pinned and back up its
state. Inngest documents single-node mode as beta; confirm feature support and
recovery expectations before treating this as a high-availability production
service. The application points its SDK to `http://inngest:8288` and Inngest
syncs the function endpoint at `http://app:3000/api/inngest`.

## Database, auth and demo document

The dedicated Supabase Compose stack runs migrations in `database/migrations/`
in numeric order, including storage buckets/policies and Realtime setup. Its
private migration service records each applied file and waits for the database
health check. The local helper `scripts/db-migrate.sh` targets a development
container name and must not be run against production. Verify storage buckets
`documents` (PDFs, public read) and `extracted-text` (private) exist after
migrations complete.

Create the official account, sign in, then upload
`07072026 Facilitation of Assembly Picketing and Demonstration Bill 2026.pdf`.
The current fixed participation areas are budgeting, planning, healthcare,
education, and transport; use Planning for this demo. Wait for extraction,
English/Swahili summaries, and embedding generation to finish before publishing.
Then verify from a separate browser session: public listing, PDF, summaries,
chat answers with citations, and comment submission through citizen magic-link
signup.

## Isolation and live acceptance checks

- Verify the target server and exact app/resource IDs in Coolify; stop if any
  selected resource belongs to another project.
- Use unique `bajetai-*` names and private resource networks; no shared DB,
  storage, or app volumes with other projects.
- Do not publish host ports. Coolify proxy routes only the two HTTPS domains to
  their designated service/internal port.
- Confirm Supabase DB, Storage, Studio, Supavisor, and Inngest are not reachable
  via public host ports or unintended domains.
- Confirm both DNS records resolve to `158.220.86.215`, certificates are valid,
  HTTP redirects to HTTPS, health checks pass, auth callback works, and the
  production browser bundle points to the Supabase API hostname.
- Check application and Inngest logs, upload/process/publish the PDF, and verify
  the public flow from outside an authenticated admin session.
- Set up and confirm database, storage, and Inngest-volume backups before
  announcing the site as live.
