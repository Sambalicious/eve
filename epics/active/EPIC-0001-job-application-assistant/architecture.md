# EPIC-0001 architecture

Inputs: `prd.r1.md`, `CONTEXT.md`, `gherkin/` (222 scenarios, OQ-G1 to OQ-G7), ADR 0001 to 0003. Proposed ADRs 0004 to 0007 accompany this document. Facts checked against official documentation on 2026-10-16 carry a source number from the "Sources" table at the end of "Key design decisions". Claims marked **unverified** were not confirmed against a primary source.

### Core technical problem

The hard part is submitting a real job application in the Candidate's name exactly once, with no guessed answers, on third-party forms we don't control, while an unattended process runs on a server. None of the three Application Systems offers a usable submission API to us. The Greenhouse and Lever application POST endpoints require the employer's own API key [S1][S2], and Ashby's public posting API is read-only [S3]. Every submission is therefore a headless-browser session on the employer's hosted form. That session can crash, time out, or land on a page with no confirmation. Each of those outcomes must resolve to Confirmed Submission, Uncertain Submission, or Blocked Application, and must never lead to a second click. The same session has to respect the daily cap, the duplicate rules, the global pause, and the USD 50 monthly ceiling under concurrency. All the while, a language model that reads untrusted job pages proposes the answers. Discovery, ranking, documents, email, and the dashboard are plumbing around that one irreversible step.

### Architecture decision

**Modular monolith: one NestJS-on-Fastify codebase in `apps/api`, deployed as two processes (`api` and `worker`) from the same image, with PostgreSQL as the single system of record and job queue, on one small VPS.** The `api` process serves the dashboard's static files and the authenticated HTTP API. The `worker` process runs scheduled discovery, evaluation, document generation, submission (Playwright Chromium), Gmail ingestion, notifications, and retention. Both processes share module code and coordinate only through Postgres rows, row locks, and `LISTEN/NOTIFY`. One Candidate, five submissions a day, and a few dozen postings a day do not justify more than this.

I ruled out microservices, because each extra deployable adds hosting cost against a USD 50 ceiling and splits the transactions that enforce the cap, duplicates, and spend. Serverless is out because Mastra's built-in scheduler and a headless browser both need a long-lived host [S6], and per-invocation Chromium is the most expensive way to run it. A managed queue such as Redis or Inngest adds a second store, and then the "exactly once" guarantee would span two systems. A single process was a close call. I split `api` from `worker` so a hung or memory-hungry Chromium cannot take down the dashboard the Candidate needs to see what went wrong. Both are still one build and one Compose file.

### System context diagram

```mermaid
flowchart LR
  subgraph Candidate side
    C[Candidate browser]
    GM[(Candidate personal Gmail)]
  end

  subgraph VPS["VPS (Docker Compose)"]
    CADDY[Caddy: TLS, reverse proxy]
    subgraph API["api process (NestJS on Fastify)"]
      AUTH[Auth: Google OIDC, session cookie]
      HTTP[REST API + static dashboard bundle]
    end
    subgraph WORKER["worker process (same codebase)"]
      SCHED[pg-boss cron + queues]
      DISC[Discovery]
      EVAL[Eligibility, Match, ranking]
      DOCS[Tailored Documents: render + validate]
      SUB[Submission state machine + ATS adapters]
      PW[Playwright Chromium]
      MAIL[Gmail ingestion: Outcomes]
      OUTBOX[Notification outbox sender]
      RET[Retention job]
    end
    GATE[ModelGateway: provider approval gate + cost reservation]
    MASTRA[Mastra agents: tool-less, structured output]
    PG[(PostgreSQL: records, ledger, queue, sessions)]
    FS[(Volume: Tailored Document files)]
  end

  subgraph External
    ATSAPI[Greenhouse / Lever / Ashby public job board APIs]
    ATSFORM[Employer hosted application forms]
    REMOTE[Verified remote-job boards: OQ 1]
    AIP[Approved AI provider: not chosen]
    GAPI[Gmail API, gmail.readonly]
    GOIDC[Google OIDC sign-in]
    SMTP[Outbound email service]
    FX[Published FX reference rates]
    BK[(Off-box encrypted backups)]
  end

  C -->|HTTPS| CADDY --> HTTP
  C -->|sign-in redirect| GOIDC --> AUTH
  HTTP <--> PG
  SCHED --> DISC & EVAL & DOCS & SUB & MAIL & OUTBOX & RET
  DISC -->|GET| ATSAPI
  DISC -->|GET| REMOTE
  EVAL --> FX
  EVAL & DOCS & SUB & MAIL --> GATE --> MASTRA -->|only if approved| AIP
  SUB --> PW -->|fill + submit| ATSFORM
  MAIL -->|read-only| GAPI --- GM
  OUTBOX --> SMTP -->|email| GM
  DISC & EVAL & DOCS & SUB & MAIL & OUTBOX & RET <--> PG
  DOCS <--> FS
  PG & FS -->|nightly| BK
```

Boundaries:

- **Trust boundary 1, the browser.** The dashboard is static. It holds no secrets and receives data only through the session-authenticated API on the same origin.
- **Trust boundary 2, untrusted content.** Job pages, form labels, and emails enter only as data fields in structured-output prompts. No agent has tools. Model output is a proposal that backend code validates against the rules before anything happens.
- **Trust boundary 3, the AI provider.** Every model call passes through `ModelGateway`. With no approved provider it has no credentials and no client, so no request can leave.
- **The irreversible edge** is `SUB → PW → ATSFORM`. Only the submission state machine may cross it, and only once per Application.

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Deployment unit | Modular monolith, one image, two processes (`api`, `worker`) plus Postgres and Caddy in Docker Compose on one VPS. ADR 0004. | One place to debug, one bill. The process split isolates Chromium from the dashboard. | Hard |
| Data store | PostgreSQL 17, self-hosted in the Compose stack, as the only system of record. Tailored Document files on the same volume. | Row locks and transactions enforce the cap, duplicates, and spend atomically. A managed Postgres costs USD 6 to 38 a month on the platforms checked [S7][S8], which the ceiling can't absorb. | Hard |
| Job queue and scheduling | `pg-boss` on the same Postgres [S16] (cron, singleton jobs, per-queue retry policy). Discovery cron `0 8 * * *` in `Africa/Lagos`. | No second store. Each queue can have its own retry policy, and the submission queue has retries off. Mastra's scheduler needs `startWorkers()` and its own storage [S6][S5], which would duplicate this. | Medium |
| Sync vs async | Dashboard reads and settings writes are synchronous HTTP. Everything that touches an external system is an async job. A pasted link creates a job and returns at once. | External calls are slow and fail. Jobs make pause, cost checks, and crash recovery possible at step boundaries. | Easy |
| Submission method | Hosted application form in Playwright Chromium for all three Application Systems. ATS POST APIs are not used. ADR 0005. | Greenhouse and Lever POST endpoints need the employer's API key [S1][S2]. Ashby exposes no public apply endpoint [S3]. | Hard |
| Submission safety | Persisted state machine with a committed "point of no return" (`submitting`) before the final click. Queue retries are off. Any Application found in `submit_claimed` or `submitting` after a crash becomes an Uncertain Submission. ADR 0005. | This makes "never blind-retry" a property of the data rather than of worker code. | Irreversible after launch (records depend on it) |
| Cap, duplicate, and same-company checks | Single Postgres transaction with `SELECT ... FOR UPDATE` on a per-WAT-day counter row. Unique index on the requisition key. Checks run immediately before the claim. | The concurrency scenarios ("two attempts at count 4 start only one", "two concurrent attempts create one Application") need serialization at the database. | Hard |
| AI integration | `@mastra/core` agents built inside a Nest provider. `@mastra/nestjs` is not used, because it supports only the Express platform and throws on Fastify [S4]. Agents are tool-less and return Zod structured output [S5]. ADR 0006. | Keeps ADR 0001 (Fastify, Mastra inside the backend). No Mastra HTTP routes are exposed. | Medium |
| AI provider gate | `ModelGateway` port. Provider credentials live encrypted in the database and are loaded only when an approved-provider record with terms exists. No provider key in environment variables. ADR 0006. | PRD 1.2 needs a hard, testable zero-call state. | Medium |
| Authentication (OQ-G7) | Sign in with Google (OIDC, `openid email` only), allowlisting the Candidate's Google account `sub`. Server-side session in Postgres, `HttpOnly; Secure; SameSite=Lax` cookie, CSRF header on mutations. ADR 0007. | Single user, no password storage, inherits Google 2-step verification. The same Google Cloud project already exists for Gmail consent. | Medium |
| Caching | None beyond Postgres. Approved FX rates are cached per evaluation day. Employer industry classification is cached per company. Provider-side prompt caching of the Career Profile prefix where the approved provider supports it. | At this volume a cache layer adds failure modes and saves nothing. | Easy |
| Notifications | Transactional outbox table written in the same transaction as the state change. A separate sender job with retries reads it. | AC 6.15 asks that a failed notification never resubmit. The sender cannot reach submission code at all. | Medium |
| Cost metering | Append-only spend ledger with reserve-then-reconcile, serialized on a per-month row lock. Fixed hosting cost accrues on the 1st of each month. | Gherkin "two concurrent paid actions cannot jointly cross the ceiling". Hosting is part of the USD 50, so variable headroom must subtract it up front. | Medium |
| Global pause | `control_state` row read at every job step boundary and between browser actions. `NOTIFY pause` wakes workers. Pre-click work aborts cleanly. A click already sent resolves to Uncertain Submission. | AC 10.1 (within one minute) and the "pause during submit" scenario. | Easy |
| Document rendering | The model returns structured sections where each claim cites Career Profile fact IDs. Backend validation runs first, then deterministic rendering: DOCX via a DOCX library, PDF via Chromium print of an HTML template, then PDF text-extraction comparison. | Truthfulness is checked in code. Rendering never depends on the model. | Easy |
| Time | Timestamps stored in UTC. A `wat_day` date column (IANA `Africa/Lagos`) is computed at write time for cap and summary grouping. | WAT is UTC+1 with no DST, but an IANA zone keeps the editable-zone backlog item open. | Easy |
| Secrets at rest | Gmail refresh token, AI key, and email credentials encrypted with AES-256-GCM using a key from the host environment. Never returned by the API. | Gherkin "the dashboard holds no credentials". A database dump alone does not leak tokens. | Easy |

#### Why the job board APIs matter for discovery

Employer job boards are read through public, unauthenticated GET APIs. That's the cheapest, terms-friendly Job Source:

| Application System | Discovery endpoint | Fields the design depends on | Gaps |
|---|---|---|---|
| Greenhouse | `GET boards-api.greenhouse.io/v1/boards/{board_token}/jobs?content=true`, and per job `?questions=true&pay_transparency=true` [S1] | `requisition_id`, `absolute_url`, `questions` (with `required`, field types, select values), `demographic_questions`, `pay_input_ranges` | `requisition_id` can be absent. Greenhouse says its hosted form has "built-in spam protection measures" [S1]. |
| Lever | `GET api.lever.co/v0/postings/{site}?mode=json` [S2] | `id`, `hostedUrl`, `applyUrl`, `workplaceType`, `country`, `salaryRange`, `descriptionPlain` | No requisition ID. Custom questions are not exposed by the API [S2], so the form must be read in the browser. |
| Ashby | `GET api.ashbyhq.com/posting-api/job-board/{name}?includeCompensation=true` [S3] | `jobUrl`, `applyUrl`, `isRemote`, `workplaceType`, `employmentType`, `compensation` tiers | No requisition ID and no question schema. The form must be read in the browser. |

Greenhouse's public question schema lets the backend decide before opening a browser whether every required question has an Approved Answer. That saves browser time and AI tokens on postings that will block anyway. Lever and Ashby need a browser read of the form first.

**Requisition key.** Lever and Ashby publish no requisition ID. The requisition key is therefore `(normalized employer application URL, requisition ID)`, where requisition ID falls back to the Application System's posting ID (Lever `id`, the Ashby job UUID in `jobUrl`, the Greenhouse job post `id` when `requisition_id` is empty). Existing applications entered without a requisition ID match on normalized URL alone. This reads PRD 1.6 ("requisition ID if known") as an implementation detail. The product-manager should confirm it, but it does not block engineering.

#### Decisions for the Candidate

**1. AI provider (PRD open question 2, blocking for any real career-data processing).** The architecture works with any provider behind `ModelGateway`. The table states facts from each provider's own pages on 2026-10-16. It is not a recommendation of a provider.

| Option | Training on API data | Retention of prompts and responses | Example low-cost model, price per 1M tokens (input / output) | Est. AI cost per month at the volume below |
|---|---|---|---|---|
| OpenAI API | Not used for training unless you opt in [S9] | Abuse-monitoring logs up to 30 days by default. Zero Data Retention requires approval by sales [S9]. The Responses API stores application state for 30 days unless `store=false` [S9]. | `gpt-6-luna` USD 0.10 / 0.50 [S12] | about USD 3 |
| Anthropic API | Not used for training by default. Thumbs-up/down feedback is retained 5 years and may be used [S10] | Inputs and outputs deleted within 30 days, except Usage Policy flags (up to 2 years) or a zero-retention agreement [S11] | Claude Haiku 5.5 USD 0.10 / 0.50 for prompts up to 100k tokens [S13] | about USD 3 |
| Google Gemini API, **paid tier only** | Paid Services: prompts and responses not used to improve products [S14] | Logged "for a limited period of time" for abuse detection, period not stated, may be cached in any country [S14] | Gemini 3.1 Flash-Lite USD 0.15 / 1.25 [S15] | about USD 6 |
| Google Gemini API, free tier | **Used to improve Google products, and human reviewers may read inputs and outputs** [S14] | Not stated | Free | USD 0, but it fails the PRD's "acceptable terms" intent for career data. I do not consider it a valid option. |

The volume assumption is about 14M input and 3M output tokens a month (derivation under "Scalability and constraints"). Mid-tier models such as Claude Sonnet 5.5 or `gpt-6.1-sol` (USD 2 / 10) [S12][S13] would cost about USD 57 a month at that volume, which breaks the ceiling on their own. My recommendation is to pick any provider whose paid API terms you accept, use its cheapest model for extraction, Match, and form mapping, and judge document quality on that same model during the Activation Gate. Move only document drafting to a mid-tier model if the five samples are not good enough, and only if the ledger shows headroom.

**2. Hosting (PRD open question 3, blocking for deployment).** Recommendation: a plain VPS with at least 2 vCPU and 4 GB RAM, Docker Compose, in a European or US-East region.

| Option | Verified price | Fit |
|---|---|---|
| DigitalOcean Basic Droplet, 2 vCPU, 4 GiB | USD 24/month, with a monthly cap [S7] | Fits. Verified ceiling-safe baseline. |
| DigitalOcean Basic Droplet, 1 vCPU, 2 GiB | USD 12/month [S7] | Works with swap and one Chromium at a time. Tight: Postgres, two Node processes, and Chromium share 2 GiB. |
| Hetzner Cloud CPX22, 2 vCPU, 4 GB | Price not readable from the page (client-rendered) [S17]. **Unverified**, likely below DigitalOcean. | Fits if the console price confirms it. Primary IPv4 costs EUR 0.50/month extra [S18]. |
| Fly.io `shared-cpu-2x`, 2 GB, plus volume | USD 13.39 + USD 0.15/GB volume [S8] | Fits, but there is no monthly cap and more moving parts. |
| Render 1 CPU / 2 GB web service plus Postgres | USD 25 + USD 6 to 19 [S19] | Leaves too little for AI. Not recommended. |

I recommend Hetzner CPX22 if its console price is under USD 12, and otherwise DigitalOcean 2 vCPU / 4 GiB at USD 24. Check the hard question during the Activation Gate: whether hosted forms reached from a datacenter IP present CAPTCHAs.

**3. Outbound email (PRD open question 4, non-blocking).** Recommendation: send through the separate sending account the PRD already assumes, using SMTP, at USD 0. Resend's free plan (3,000 emails a month, 100 a day) is the fallback [S20]. Expected volume is under 20 emails a day. Either option sits behind a `Mailer` port.

**4. Dashboard authentication (OQ-G7).** Recommendation: Sign in with Google, allowlisted to the Candidate's account. Details are in ADR 0007 and under "Data flow".

**5. Gmail OAuth publishing status.** A Google Cloud project in "Testing" status with an external user type gets refresh tokens that expire in 7 days [S21]. Google's policy page says personal-use apps (fewer than 100 users) in production may skip verification, with users clicking through an "unverified app" warning [S22]. Whether this holds for the restricted `gmail.readonly` scope is **unverified**. Recommendation: publish the project as "In Production", unverified, and click through the warning once. The design treats a revoked or expired token as a state: Gmail processing stops, the daily summary reports it, and the dashboard offers re-consent.

#### Architectural impact of product open questions (decisions stay with the product-manager)

- **OQ-G2 (sponsorship result for remote postings).** Eligibility results are a Postgres enum per rule. Adding a `not_applicable` value is cheap before the first migration and awkward after. Decide before backend schema work.
- **OQ-G3 (cap overflow: wait or skip).** The state machine supports both through a `deferred` status. "Wait" needs a carry-over ordering rule against the next day's newly ranked postings, plus re-checking that the posting is still open. "Skip" needs neither. Neither choice changes the cap transaction.
- **OQ-G4 (resume after cost pause).** The design keeps `cost_paused` separate from the Candidate's `global_paused`. A month rollover can clear the cost pause without lifting a pause the Candidate set. Either resume trigger fits.
- **OQ-G5 (strong core Match threshold).** Stored as an editable setting, read by backend ranking code, never by the prompt.
- **OQ-G6 (CSV import format).** An import endpoint writes the same `existing_application` rows as single entry. Only parsing changes.

#### Sources

| # | Source | Used for |
|---|---|---|
| S1 | https://developers.greenhouse.io/job-board.html | Public GET endpoints, `questions`, `pay_input_ranges`, POST needs employer API key, spam protection note |
| S2 | https://github.com/lever/postings-api | Public postings fields, apply POST needs API key, custom questions not exposed |
| S3 | https://developers.ashbyhq.com/docs/public-job-posting-api | Read-only posting API fields |
| S4 | https://mastra.ai/reference/server/nestjs-adapter.md | `@mastra/nestjs` is Express-only and throws on other adapters. `startWorkers()` required for schedules. |
| S5 | https://mastra.ai/docs/agents/structured-output.md | Zod structured output, `errorStrategy` |
| S6 | https://mastra.ai/docs/workflows/scheduled-workflows.md | Built-in scheduler needs a long-lived host, not serverless |
| S7 | https://www.digitalocean.com/pricing/droplets | Droplet prices and monthly cap |
| S8 | https://fly.io/docs/about/pricing/ | Fly Machine, volume, Managed Postgres prices |
| S9 | https://platform.openai.com/docs/guides/your-data | OpenAI training and retention |
| S10 | https://privacy.anthropic.com/en/articles/7996868-is-my-data-used-for-model-training | Anthropic training |
| S11 | https://privacy.anthropic.com/en/articles/7996866-how-long-do-you-store-my-organization-s-data | Anthropic retention |
| S12 | https://developers.openai.com/api/docs/pricing.md | OpenAI prices |
| S13 | https://docs.anthropic.com/en/docs/about-claude/pricing.md | Anthropic prices |
| S14 | https://ai.google.dev/gemini-api/terms | Gemini paid vs unpaid data use |
| S15 | https://ai.google.dev/gemini-api/docs/pricing | Gemini prices |
| S16 | https://timgit.github.io/pg-boss/ | Postgres job queue with cron and retry policies |
| S17 | https://www.hetzner.com/cloud/regular-performance | Hetzner CPX plan specs (prices not readable) |
| S18 | https://docs.hetzner.com/cloud/servers/overview/ | Hetzner IPv4 charge |
| S19 | https://render.com/pricing | Render prices |
| S20 | https://resend.com/pricing | Resend free plan limits |
| S21 | https://developers.google.com/identity/protocols/oauth2 | 7-day refresh token expiry in Testing status |
| S22 | https://support.google.com/cloud/answer/13464323 | Personal-use apps and verification |
| S23 | https://playwright.dev/docs/docker | Running Chromium in Docker with a non-root user and seccomp profile |

Unverified, to confirm in an engineering spike before the dependent code is written:

- That a Mastra `Agent` accepts an AI SDK model instance (or a `MastraModelGateway`) constructed at runtime with a credential from the database and a wrapped `fetch`. ADR 0006 depends on this. The fallback is a thin direct provider client behind the same `ModelGateway` port, with Mastra used only where it adds value.
- Hetzner CPX22 current price.
- CAPTCHA presence on Lever and Ashby hosted forms. Greenhouse states it has spam protection [S1], but the mechanism is not documented.
- Unverified-production behavior for the restricted `gmail.readonly` scope.
- The FX source. The ECB daily reference rates are the planned source. Its terms and format were not fetched.

### Data flow

#### Journey 1: daily discovery, evaluation, and ranking

1. At 08:00 `Africa/Lagos`, pg-boss fires `discovery.daily` as a singleton job. The job reads `control_state`. If `global_paused` or `cost_paused` is set, it records a skipped run and stops.
2. For each enabled Job Source with `verified_at` and `verified_basis` set, it calls the public GET endpoint. Discovery calls cost USD 0 but are still recorded in the ledger as zero-cost actions for the audit trail.
3. Each posting is normalized into `job_posting` with the requisition key, Application System, raw text, structured fields (location, workplace type, pay range, employment type), and `discovered_at`. The unique index on the requisition key with `INSERT ... ON CONFLICT DO NOTHING` stores it once, even when two sources or a pasted link race.
4. A deterministic pre-filter drops postings before any AI cost: unsupported Application System (stored as skipped with reason), title not in a software-role list, or an existing Application, existing application, or minimal requisition record for the key.
5. `evaluate.posting` jobs run per surviving posting:
   - `ModelGateway.reserve(estimate)` locks the month ledger row. It refuses if `spent + reserved + estimate > 50.00` and sets `cost_paused`. Otherwise it inserts a reservation.
   - The extraction agent receives the posting text as a delimited data field. It returns a Zod object with candidate facts (location statements, Nigeria or Africa exclusions, sponsorship statements, pay ranges, hours, employer business, employment type, core responsibilities, mandatory prerequisites, nice-to-haves), each with a verbatim quote.
   - The backend discards any quote that is not a substring of the stored posting text. It prefers structured API fields (for example Greenhouse `pay_input_ranges`, Ashby `compensation`, Lever `salaryRange` and `workplaceType`) over model output. It then computes each Eligibility rule as met, Unverified, or violated in code, including FX and hourly conversion, the 23:00 WAT cutoff, the five excluded relocation countries, and the industry list. Deterministic keyword floors (for example "unable to sponsor", "casino", "betting") can force `violated`. Model output can never turn a keyword-floor violation into `met`.
   - If Eligibility has no violation, the Match agent maps each core responsibility and mandatory prerequisite to Career Profile fact IDs. The backend checks that the fact IDs exist in the approved profile. Any uncovered mandatory prerequisite means skip. The coverage share is compared to the stored threshold (OQ-G5).
   - Ranking by Role Preference happens in code from a role-family classification and the people-management flag.
   - Results are written to `eligibility_result` (rule, result, quote) and `match_evidence`. The ledger reservation is reconciled with actual tokens times the stored price table.
6. Ranked eligible postings become `application` rows in status `prepared`, and `documents.generate` jobs are queued, up to the remaining day's slots plus a small buffer for postings expected to block.

#### Journey 2: one automatic submission

```
prepared → documents_ready → ready ─┬─▶ blocked (missing answer, login, CAPTCHA, assessment,
                                     │            same-company review, personal-data request)
                                     ├─▶ deferred (cap reached; behaviour per OQ-G3)
                                     └─▶ submit_claimed ─▶ submitting ─┬─▶ confirmed
                                          (pre-click,      (POINT OF   ├─▶ uncertain ─▶ confirmed | not_submitted
                                           abortable)      NO RETURN)  └─ (crash) ─▶ uncertain
```

1. **Documents.** The document agent receives only approved Career Profile facts (by ID) and the posting summary. It returns structured resume and cover letter sections. Every claim carries fact IDs. The validator rejects any claim whose fact IDs are missing, or whose numbers, dates, titles, or skill tokens do not appear in the cited facts. A rejection leaves the Application blocked internally with reason `unsupported_claim` and it does not proceed. Rendering produces PDF and DOCX files on the volume. A PDF text extraction is compared to the source text. File paths and hashes go into `tailored_document`.
2. **Form read.** For Greenhouse, the question schema comes from the public API. For Lever and Ashby, a Playwright session opens `applyUrl` and extracts form fields (label, type, required, options) without typing anything. A login wall, CAPTCHA widget, email verification, or assessment link found here means `blocked` with that reason, and no AI call is made.
3. **Answer mapping.** Code classifies every required field into a category: identity, contact, resume or cover letter upload, location, work authorization, sponsorship, salary (gross or current), sensitive (demographic, disability, veteran), personal data with no application purpose (bank, national ID), declaration or signature, or free question. Location, authorization, and sponsorship answers come from settings. Sponsorship need is always "yes". Sensitive and salary questions take only explicitly approved answers. For free questions, the mapping agent may choose only among Approved Answer IDs or `none`. The backend checks that the chosen answer is compatible with the field type and options. Any required field left without an approved value means `blocked` with reason `missing Approved Answer`. A proposed answer that is not an Approved Answer is discarded, which covers "model output proposes '2 weeks'".
4. **Claim (one transaction).** Lock `submission_day` for today's `wat_day` with `FOR UPDATE`. Re-check `global_paused`, `cost_paused`, the Activation Gate, the duplicate key against `application`, `existing_application`, and `requisition_record`, and the same-company active rule. Count the day's slots as automatic Applications in `confirmed`, `submit_claimed`, or `submitting` for this `wat_day`. If the count is already 5, mark `deferred` and commit. Otherwise reserve the browser cost in the ledger, set `submit_claimed` with an `attempt_id`, and commit. Unresolved Uncertain Submissions are not in the count, as r1 decided.
5. **Fill.** Playwright fills fields and uploads files. It checks `control_state` between actions. If paused, it closes the context and returns the Application to `ready`. This is safe because nothing was submitted.
6. **Point of no return.** Commit `status = submitting`, `submit_clicked_at = now()`, then click submit. If the worker dies after this commit, boot-time recovery moves every `submitting` and `submit_claimed` row to `uncertain` and never re-queues them. `submit_claimed` rows go to `uncertain` too, because the system cannot prove the click did not happen after a partial commit.
7. **Evidence.** Within a bounded wait, look for a confirmation page (URL or text pattern per Application System) or an application ID. If found: `confirmed`, store a screenshot and the extracted text as evidence, and insert a `notification_outbox` row in the same transaction. If not: `uncertain`, with an outbox row that feeds the daily summary. The submission job ends with no retry in either case.
8. **Notify.** A separate `notify.send` queue with retries sends from the outbox. Its code path imports no submission code, so a test that forces SMTP failure can assert one click.

Activation Gate samples follow the same flow with `origin = sample`. Approval in the dashboard triggers the claim. The claim skips the day counter (samples do not use the cap) and still runs every other check. Before `activation_gate.passed_at` is set, the claim transaction rejects `origin = automatic` and logs the attempt (AC 2.2).

#### Journey 3: Gmail Outcome tracking

1. `gmail.poll` runs every 15 minutes, skipping if paused or if no valid token exists. It calls `users.messages.list` with a query built from a deterministic sender allowlist: Greenhouse, Lever, and Ashby sending domains plus the email domains of companies with an Application. It records the last `historyId`.
2. For each candidate it fetches the message. Attachments are never fetched. It tries a deterministic match first: requisition ID or posting ID in the body, a reply in the thread of a stored confirmation email, or company and role title against exactly one Application.
3. Only messages that passed the sender allowlist may go to the Outcome classifier agent, and only through `ModelGateway`, so never without an approved provider. The agent returns `{type: confirmation | rejection | interview_invitation | request_for_action | not_application_related}`.
4. `not_application_related` means the message is dropped without being stored. One clear match records an `outcome` row with an email excerpt, unique on Gmail message ID so reprocessing records one Outcome. A confirmation on an `uncertain` Application converts it to `confirmed`. Zero or several matches create an `unmatched_message`.
5. No Gmail write call exists in the codebase. The OAuth client requests `gmail.readonly` only, and a test asserts the granted scope string.

#### Dashboard sign-in (OQ-G7)

1. An unauthenticated `GET /api/*` returns 401 with no body data. The SPA redirects to `/auth/google`.
2. The backend runs the OIDC authorization code flow with PKCE, scopes `openid email`, and checks that the ID token `sub` equals the stored Candidate `sub`, which is captured once during installation with a one-time setup token.
3. On success it creates a `session` row (random 256-bit ID, 14-day idle expiry) and sets the cookie. Mutations need a CSRF token header that matches the session.
4. Links in emails point to dashboard routes such as `/applications/:id`. They carry no secret, so a forwarded email exposes nothing.

### Scalability and constraints

The design targets one Candidate, a few dozen postings a day, and five submissions a day. It breaks in these places, in this order:

1. **Budget, not load.** The first wall is the USD 50 ceiling. Assumed daily AI volume: 50 postings extracted (4k in, 0.6k out each), 15 matched (6k in, 0.8k out), 8 document pairs (16k in, 6k out), 8 form mappings (3k in, 0.5k out), 20 email classifications (1.5k in, 0.1k out). That totals about 470k input and 96k output tokens a day, or about 14M input and 3M output a month. Low-cost models cost USD 3 to 6 a month at that volume. Mid-tier models cost about USD 57 a month and cannot fit. If the remote-job boards in OQ 1 raise postings to 500 a day, extraction becomes about USD 25 a month even on cheap models. The fix is a stricter deterministic pre-filter, not more budget.
2. **Memory on a 2 GB host.** Postgres, two Node processes, and Chromium together peak around 1.5 to 2 GB (**estimate, unmeasured**). Only one Chromium context runs at a time, and the submission queue has concurrency 1. A 4 GB host removes this constraint.
3. **Hosted-form friction.** This is the real product risk. Greenhouse's form has spam protection [S1], and forms reached from a datacenter IP may show CAPTCHAs. With no bypass allowed, each one becomes a Blocked Application. If most Greenhouse forms block, automation saves little. The Activation Gate samples should measure the block rate per Application System before anyone tunes anything else.
4. **Form drift.** Lever and Ashby adapters rely on DOM structure. A front-end change at either breaks reading or confirmation detection. Breakage resolves to Blocked Application or Uncertain Submission, never to a false Confirmed Submission, because confirmation needs positive evidence.
5. **10x Candidates.** This design does not serve multiple Candidates, and the PRD excludes it. Ten installations would be ten Compose stacks. A shared multi-tenant service would need tenant keys on every table, per-tenant ledgers and caps, and per-tenant Gmail credentials. That is a rewrite of the data layer, not a scaling exercise.

### Hard-to-reverse decisions

1. **Postgres as the only store and the queue (ADR 0004).** Every rule that must hold under concurrency (cap, duplicates, spend, exactly-once claim) is a transaction on it. Moving the queue to another system later would split those transactions. I'm making the call because one store is the cheapest way to make those guarantees provable.
2. **Hosted-form browser submission (ADR 0005).** Adapters, evidence capture, and the block taxonomy are all built around a browser. Nothing else is available: the POST APIs need employer keys [S1][S2].
3. **The submission state machine and its point of no return (ADR 0005).** Application history and the Uncertain Submission semantics are stored in these states. Changing them after launch means migrating real records the Candidate relies on to know what was sent in their name. The states map one-to-one to CONTEXT terms, so I don't expect to change them.
4. **Requisition key with posting-ID fallback.** Duplicate prevention for 12 months, and longer through minimal requisition records, depends on the key's shape. Changing normalization later can let a duplicate through. The product-manager should confirm the fallback before the first migration.
5. **Mastra used through `@mastra/core` only, with tool-less agents (ADR 0006).** The prompt-injection defence rests on agents having no tools and backend validation of every output. Adding tool-using agents later would reopen the untrusted-content analysis. The trade is less agent flexibility for a much smaller attack area, which is right for a system that submits in someone's name.
6. **Google as the dashboard identity provider (ADR 0007).** Losing the Google account would lock the Candidate out of the dashboard. The Gmail integration already depends on that account, so this adds no new single point of failure. A recovery path (re-run the setup token from the host shell) covers it.

### What this design defers

- Remote-job board adapters. Each one waits on OQ 1 verification. The `JobSource` port exists and employer boards plus pasted links ship first.
- Exact Lever and Ashby confirmation-page signatures. The adapter interface defines them, and they get captured during Activation Gate samples.
- High availability, multi-region, read replicas, and zero-downtime deploys. A deploy restarts both processes. Boot recovery handles any submission in flight.
- Horizontal scaling and any multi-Candidate support.
- Observability beyond structured JSON logs to the host, a `/health` endpoint, the ledger, and the daily summary. No hosted APM.
- Model evaluation pipelines and Mastra Studio in production. Studio may run locally against fixtures only.
- Automatic reconciliation against provider billing APIs. The ledger reconciles against token usage times a stored price table. Comparison with provider invoices is manual.
- Browser handoff, reply drafting, more Application Systems, LinkedIn, post-relocation profile, and Match tuning (PRD future backlog).
- 📌 POST-LAUNCH: disk encryption of the VPS volume beyond the field-level encryption of secrets. Most VPS providers encrypt at the platform level, which is **unverified** per provider.

### TL;DR for downstream agents

Job Assistant is a modular monolith: one NestJS-on-Fastify codebase in `apps/api`, run as an `api` process (static dashboard plus session-authenticated REST) and a `worker` process (pg-boss jobs, Playwright Chromium, Gmail polling, outbox sender). Self-hosted PostgreSQL 17 is the only store and the queue, and everything runs in Docker Compose on one VPS (ADR 0004). Discovery reads the public Greenhouse, Lever, and Ashby job board APIs. Submission always uses the employer's hosted form in a browser, because the apply APIs need employer keys (ADR 0005). Mastra runs as `@mastra/core` tool-less, structured-output agents behind a `ModelGateway` that holds no credentials until the Candidate approves a provider and records its terms. `@mastra/nestjs` is not used because it is Express-only (ADR 0006). Model output is only ever a proposal: Eligibility, Match coverage, the cap, duplicates, spend, Approved Answer use, and document truthfulness are decided in backend code. The dashboard signs in with Google OIDC restricted to the Candidate's account (ADR 0007). Open items that do not block engineering: the AI provider and hosting provider (Candidate decisions), the requisition-key fallback (product-manager confirmation), OQ-G2 before the first migration, and the unverified items listed under "Sources".

- **Backend Engineer:** the submission claim is one Postgres transaction that locks the WAT-day row, and `submitting` is committed before the click. Any row found in `submit_claimed` or `submitting` at boot becomes an Uncertain Submission. Queue retries stay off for submission.
- **DevOps:** the host must keep a long-lived process and Chromium with at least 4 GB RAM (2 GB with swap at most), run Chromium as a non-root user with the seccomp profile [S23], back up Postgres and the document volume off-box nightly with at most 30-day backup retention, and record the fixed hosting cost in the ledger every month.
- **Security:** the trust boundaries are tool-less agents (job pages and emails are data only), the `ModelGateway` approval gate with no key in the environment, field-level encryption of the Gmail token and AI key, and a single allowlisted Google `sub` with a same-origin `SameSite=Lax` session plus CSRF header. Note that backups hold deleted records until they age out (at most 30 days), and the AI provider keeps data up to 30 days or as its terms state.
