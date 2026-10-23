# Eve

Eve is a personal assistant, built with Mastra AI, that works for one Candidate. It finds remote and relocation software jobs, tailors truthful application documents from the Candidate's approved Career Profile, applies through employer career sites, and reports every submission by email. Product rules and domain language are in [CONTEXT.md](CONTEXT.md).

## Layout

A pnpm and Turborepo monorepo ([ADR 0002](docs/adr/0002-pnpm-turborepo-monorepo.md)):

- `apps/api`: the NestJS backend. One image runs as two processes, `api` and `worker`.
- `apps/web`: the Vite dashboard.
- `packages/contracts`: the shared API contract.

PostgreSQL 17 is the only system of record ([ADR 0004](docs/adr/0004-postgres-single-store-modular-monolith-on-vps.md)).

## Run it

```sh
cp .env.example .env    # then fill in every value; never commit .env
docker compose up --build
```

`docker-compose.yml` starts Postgres, provisions the database roles, runs the migrations, and starts `api`, `worker`, and the submission browser with its egress proxy. Never run `docker compose down -v`: it deletes the live database and files.

Checks for the whole repo:

```sh
pnpm install
pnpm turbo run typecheck lint test build
```

## Docs

- [Backups and restore](docs/ops/backups.md): nightly encrypted backups, restore, the monthly restore drill, and off-box copies.
- [Architecture decisions](docs/adr/): one ADR per decision.
