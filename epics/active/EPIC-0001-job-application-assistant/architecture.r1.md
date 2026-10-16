# EPIC-0001 architecture (r1)

Inputs: `prd.r1.md`, `CONTEXT.md`, `gherkin/` (222 scenarios, OQ-G1 to OQ-G7), ADR 0001 to 0003, and `architecture.md` (r0). Proposed ADRs 0004 to 0008 accompany this document. Facts checked against official documentation on 2026-10-16 carry a source number from the "Sources" table at the end of "Key design decisions". Claims marked **unverified** were not confirmed against a primary source. [M1] marks my own measurement, described under "Sources".

**What changed in r1.** The Candidate asked that browser navigation and form handling on Greenhouse, Lever, and Ashby hosted forms go through the Playwright MCP server (`@playwright/mcp`), driven by a Mastra agent through `@mastra/mcp`'s `MCPClient`, instead of hand-written Playwright scripts. r1 does that and adds a backend-enforced submit fence: the model can fill a form but has no way to send it. New: ADR 0008, which amends ADR 0005 and one bullet of ADR 0006. Changed sections: core problem, architecture decision, system context, the browser rows in key decisions, Candidate decisions 1, 2, 6 and 7, journey 2, scalability and cost, hard-to-reverse decisions, deferrals, and the TL;DR. Discovery, Gmail, auth, the ledger, and the submission states are unchanged.

### Core technical problem

The hard part is still submitting a real job application in the Candidate's name exactly once, with no guessed answers, on third-party forms we don't control, from an unattended server. The Greenhouse and Lever application POST endpoints need the employer's API key [S1][S2], and Ashby's public posting API is read-only [S3], so every submission is a browser session on the employer's hosted form. r1 adds a second hard part. A language model now drives that browser. It reads untrusted page content and chooses what goes in which field. It must be able to fill fields and be unable to submit, navigate away, invent values, or see personal data, whatever the page says. Every session must still end as Confirmed Submission, Uncertain Submission, or Blocked Application, never with a second click, inside the daily cap, the duplicate rules, the global pause, and the USD 50 monthly ceiling. Accessibility snapshots are big. One Lever form measured about 52k tokens [M1]. Letting a model "look at the page" naively is now the main threat to the ceiling.

### Architecture decision

**Modular monolith: one NestJS-on-Fastify codebase in `apps/api`, deployed as two processes (`api` and `worker`) from the same image, with PostgreSQL as the single system of record and job queue, on one VPS. r1 adds two infrastructure containers to the same Compose stack: `browser` (the official Playwright MCP image, long-lived, Streamable HTTP, internal network only) and `egress` (a forward proxy that is the browser's only route out).** The `worker` owns the submission state machine, the Mastra form agent, and the only `MCPClient` that talks to `browser`. It coordinates with `api` only through Postgres.

Microservices, serverless, and a managed queue stay ruled out for the r0 reasons: hosting cost against the ceiling, split transactions, and per-invocation Chromium. The two new containers hold no business logic. `browser` is a sandbox the worker drives and `egress` is a network control. I chose a long-lived HTTP Playwright MCP container over a stdio subprocess of the worker for three reasons. A Chromium crash or memory spike stays outside the worker. The container can sit on a network with no route to Postgres or the API. And the README documents exactly this deployment of the Docker image [S24]. The cost is one internal HTTP hop per tool call, which doesn't matter at five submissions a day.

One trade-off I want stated plainly. For three known Application Systems, deterministic filling is cheaper and more predictable than a model. The model is worth its cost on custom employer questions and on layout drift. So r1 runs **deterministic-first**. Backend code fills every field it can classify, through Playwright MCP tool calls, with no model. The form agent handles only the fields left over. Every browser operation goes through Playwright MCP, as the Candidate asked. Candidate decision 6 covers the agent-first alternative.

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
      SUB[Submission state machine]
      FENCE[Submit fence: fill verification + backend-only submit click]
      FORMAGENT[Mastra form agent: backend wrapper tools only]
      BSESS[BrowserSession: one MCPClient per attempt]
      MAIL[Gmail ingestion: Outcomes]
      OUTBOX[Notification outbox sender]
      RET[Retention job]
    end
    GATE[ModelGateway: provider approval gate + cost reservation]
    MASTRA[Mastra agents: tool-less except the form agent]
    PG[(PostgreSQL: records, ledger, queue, sessions)]
    FS[(Volume: Tailored Documents + browser evidence)]
    UP[(Volume: per-attempt upload dir)]
    subgraph SANDBOX["browser-net: worker, browser, egress only"]
      PWMCP[browser: Playwright MCP, headless Chromium, isolated, HTTP :8931/mcp]
      EGRESS[egress: forward proxy, per-attempt host allowlist]
    end
  end

  subgraph External
    ATSAPI[Greenhouse / Lever / Ashby public job board APIs]
    ATSFORM[Employer hosted application forms + the hosts they load]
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
  EVAL & DOCS & MAIL & FORMAGENT --> GATE --> MASTRA -->|only if approved| AIP
  SUB --> FENCE --> BSESS
  SUB --> FORMAGENT -->|wrapper tools| BSESS
  BSESS -->|MCP over HTTP| PWMCP -->|every request| EGRESS -->|allowlisted hosts only| ATSFORM
  DOCS --> UP
  UP -. read-only mount .-> PWMCP
  MAIL -->|read-only| GAPI --- GM
  OUTBOX --> SMTP -->|email| GM
  DISC & EVAL & DOCS & SUB & MAIL & OUTBOX & RET <--> PG
  DOCS <--> FS
  BSESS -->|snapshots, screenshots| FS
  PG & FS -->|nightly| BK
```

Boundaries:

- **Trust boundary 1, the dashboard.** Unchanged. Static files, no secrets, same-origin session-authenticated API only.
- **Trust boundary 2, untrusted content.** Job pages, form labels, and emails reach models only as delimited data. The extraction, Match, document, and Outcome agents stay tool-less. The form agent is the one exception. Its tools are backend-written wrappers, never Playwright MCP tools, and each wrapper checks its arguments against backend state before anything reaches the browser. The agent never sees personal values or filled field values.
- **Trust boundary 3, the AI provider.** Unchanged. Every model call, including every form-agent step, goes through `ModelGateway`.
- **Trust boundary 4, the browser sandbox (new).** `browser` shares a Docker network only with `worker` and `egress`. Its only route out is `egress`, so it cannot reach Postgres, `api`, the host, or cloud metadata. The README says Playwright MCP "is **not** a security boundary", and that `--allowed-origins` "does not serve as a security boundary and does not affect redirects" [S24]. The boundary is therefore the Docker network plus the proxy, not MCP flags.
- **The irreversible edge** is the submit click. Only backend code in the submit fence performs it, once per Application, after committing `submitting`. No model has a tool that can reach it.

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Deployment unit | Modular monolith: one image, two processes (`api`, `worker`), plus Postgres, Caddy, `browser` (Playwright MCP), and `egress` (proxy) in Docker Compose on one VPS. ADR 0004, ADR 0008. | One place to debug, one bill. Chromium in its own container cannot take down the worker or dashboard. | Hard |
| Data store | PostgreSQL 17, self-hosted in the stack, as the only system of record. Tailored Documents and browser evidence on the same volume. | Row locks and transactions enforce the cap, duplicates, and spend atomically. Managed Postgres costs USD 6 to 38 a month on the platforms checked [S7][S8]. | Hard |
| Job queue and scheduling | `pg-boss` on the same Postgres [S16]. Discovery cron `0 8 * * *` in `Africa/Lagos`. Submission queue: concurrency 1, retries off. | No second store. Mastra's scheduler would duplicate this [S6]. | Medium |
| Sync vs async | Dashboard reads and settings writes are synchronous HTTP. Anything touching an external system is an async job. | Pause, cost checks, and crash recovery happen at step boundaries. | Easy |
| Submission method | Hosted application form for all three Application Systems. ATS POST APIs unused. ADR 0005. | Greenhouse and Lever POST endpoints need the employer's key [S1][S2]. Ashby has no public apply endpoint [S3]. | Hard |
| Browser driver (r1) | Playwright MCP as a long-lived container over Streamable HTTP at `http://browser:8931/mcp` [S24], pinned to an exact npm version and image digest (latest on 2026-10-16: 0.0.83 [S25]). The worker connects with `@mastra/mcp` `MCPClient` [S26]. No hand-written Playwright scripts. ADR 0008. | Candidate request. The README documents this Docker deployment. The package is pre-1.0, so upgrades are deliberate and re-run the browser contract tests. | Medium |
| Browser server flags (r1) | `--headless --browser chromium --isolated --port 8931 --host 0.0.0.0 --allowed-hosts browser:8931 --snapshot-mode none --no-webmcp --block-service-workers --image-responses omit --codegen none --proxy-server http://egress:3128 --init-script /guard/submit-guard.js --timeout-navigation 30000 --timeout-action 5000 --output-dir /work/out`. No `--caps`, so no vision, pdf, devtools, network, storage, or testing tools. No `--user-data-dir`, `--storage-state`, `--extension`, `--cdp-endpoint`, or `--shared-browser-context`. [S24] | `--isolated` keeps the profile in memory, so no cookie or login outlives an attempt. `--snapshot-mode none` stops every action reply from carrying a full snapshot, the largest single cost lever. `--no-webmcp` stops pages from registering their own tools. `--block-service-workers` stops page workers from serving requests the browser would otherwise make [S30]. `--allowed-hosts` is DNS-rebinding protection for the MCP endpoint [S24]. | Easy |
| Browser network boundary (r1) | `egress` is a Squid forward proxy. Before each attempt the worker writes that attempt's allowlist: the posting's application host plus a fixed, reviewed list of hosts that Application System's form needs (static assets, upload storage, reCAPTCHA). Everything else is denied. Backend code also checks the top-level page origin after every tool call and aborts on any origin other than the application host. | `--allowed-origins` and `--blocked-origins` are not a boundary and ignore redirects [S24]. A proxy sees every request, including redirects, subresources, and beacons. reCAPTCHA hosts stay reachable because blocking them would interfere with the employer's anti-bot control. | Easy |
| Form agent tools (r1) | The agent never receives Playwright MCP tools. It gets seven backend wrappers: `get_form_digest`, `search_options`, `fill_fields`, `set_choice`, `attach_document`, `report_blocker`, `finish`. Wrappers call MCP tools on the backend's client with backend-chosen arguments. No wrapper can click a button or link, press a key, navigate, run script, or type text the model wrote. ADR 0008. | Playwright MCP has no per-tool allowlist flag. Its core tools include `browser_navigate`, `browser_evaluate`, `browser_press_key`, `browser_type` with `submit: true`, and `browser_run_code_unsafe`, which the README calls "RCE-equivalent" [S24]. Filtering has to happen on our side, so the model only sees tools we wrote. | Medium |
| Submit fence (r1) | After the agent finishes, backend code reads every form control's value with a backend-authored script, compares each with the backend's answer assignments, stores a pre-submit snapshot and screenshot, commits `submitting`, installs a one-shot click guard, and then itself clicks the one submit control it located. ADR 0008. | "Backend code decides whether to submit" becomes structural. The only code path that clicks submit runs after verification and after the point of no return. | Irreversible after launch (records depend on it) |
| Submission safety | Persisted state machine. `submitting` is committed before the backend's submit click. Queue retries off. Any Application found in `submit_claimed` or `submitting` after a crash becomes an Uncertain Submission. ADR 0005. | "Never blind-retry" is a property of the data, not of worker code or the model. | Irreversible after launch |
| Form-agent budgets (r1) | Per attempt: at most 10 steps, 80k input tokens, 6k output tokens, 180 s wall time, and USD 0.03. Per month: USD 5 for all form-agent spend. Enforced with `maxSteps`, `modelSettings.maxOutputTokens`, `modelSettings.timeout.totalMs`, an `abortSignal` [S28], and a `prepareStep` hook that reserves each step's cost in the ledger before the call and keeps only the latest digest in context [S28][S29]. | Bounded spend per Application and per month, checked before each provider call. The USD caps hold even if someone configures an expensive model: it aborts sooner. | Easy |
| Cap, duplicate, and same-company checks | One Postgres transaction with `SELECT ... FOR UPDATE` on a per-WAT-day counter row. Unique index on the requisition key. Checks run immediately before the claim. | The concurrency scenarios need serialization in the database. | Hard |
| AI integration | `@mastra/core` agents built in a Nest provider. `@mastra/nestjs` unused because it is Express-only and throws on Fastify [S4]. Agents are tool-less with Zod structured output [S5], except the form agent (ADR 0008). `@mastra/mcp` is used only in the worker, only as a client. | Keeps ADR 0001. No Mastra HTTP or MCP routes are exposed. | Medium |
| AI provider gate | `ModelGateway` port. Credentials encrypted in Postgres, loaded only when an approved-provider record with terms exists. ADR 0006. | PRD 1.2 zero-call state. With no approved provider the form agent cannot run. Deterministic filling still can, and any leftover required field blocks. | Medium |
| Authentication (OQ-G7) | Sign in with Google (OIDC, `openid email`), allowlisting the Candidate's `sub`. Server-side session, `HttpOnly; Secure; SameSite=Lax` cookie, CSRF header. ADR 0007. | Single user, no password storage. | Medium |
| Caching | None beyond Postgres. FX rates per evaluation day, industry classification per company, provider prompt caching of stable prefixes (form-agent instructions and tool schemas) where supported. | A cache layer adds failure modes and saves nothing at this volume. | Easy |
| Notifications | Transactional outbox written with the state change. Separate sender with retries. | A failed notification never resubmits. | Medium |
| Cost metering | Append-only spend ledger, reserve-then-reconcile, serialized on a per-month row lock. Hosting accrues on the 1st. Form-agent spend carries its own category so the USD 5 sub-budget can be checked. | Two concurrent paid actions cannot jointly cross the ceiling. | Medium |
| Global pause | `control_state` read at every job step and after every MCP tool call. `NOTIFY pause` fires the form agent's `abortSignal`. Pre-click work aborts cleanly. A click already sent resolves to Uncertain Submission. | AC 10.1 and the "pause during submit" scenario. | Easy |
| Document rendering | Structured output with fact IDs, validated in code, then deterministic DOCX and PDF rendering and PDF text comparison. | Truthfulness is checked in code. | Easy |
| Time | UTC timestamps plus a `wat_day` column (IANA `Africa/Lagos`). | Cap and summary grouping. | Easy |
| Secrets at rest | Gmail refresh token, AI key, and email credentials encrypted with AES-256-GCM, never returned by the API, never present in `browser` or `egress`. | A database dump alone leaks no tokens. The browser holds nothing worth stealing beyond the current Application. | Easy |

#### Why the job board APIs matter for discovery

Employer job boards are read through public, unauthenticated GET APIs. That's the cheapest, terms-friendly Job Source:

| Application System | Discovery endpoint | Fields the design depends on | Gaps |
|---|---|---|---|
| Greenhouse | `GET boards-api.greenhouse.io/v1/boards/{board_token}/jobs?content=true`, and per job `?questions=true&pay_transparency=true` [S1] | `requisition_id`, `absolute_url`, `questions` (with `required`, field types, select values), `demographic_questions`, `pay_input_ranges` | `requisition_id` can be absent. Greenhouse says its hosted form has "built-in spam protection measures" [S1]. A live Greenhouse form showed a "protected by reCAPTCHA" frame [M1]. |
| Lever | `GET api.lever.co/v0/postings/{site}?mode=json` [S2] | `id`, `hostedUrl`, `applyUrl`, `workplaceType`, `country`, `salaryRange`, `descriptionPlain` | No requisition ID. Custom questions are not exposed by the API [S2], so the form must be read in the browser. |
| Ashby | `GET api.ashbyhq.com/posting-api/job-board/{name}?includeCompensation=true` [S3] | `jobUrl`, `applyUrl`, `isRemote`, `workplaceType`, `employmentType`, `compensation` tiers | No requisition ID and no question schema. A live Ashby form loaded reCAPTCHA Enterprise in invisible mode [M1]. |

Greenhouse's public question schema lets the backend decide before opening a browser whether every required question has an Approved Answer. It also lets deterministic code fill most Greenhouse forms with no model call. Lever and Ashby need a browser read of the form first.

**Requisition key.** Unchanged from r0: `(normalized employer application URL, requisition ID)`, with the Application System's posting ID as the fallback requisition ID. The product-manager should confirm the fallback before the first migration.

#### Decisions for the Candidate

**1. AI provider (PRD open question 2, blocking for any real career-data processing).** Any provider works behind `ModelGateway`. Facts from each provider's own pages on 2026-10-16. Not a recommendation of a provider.

| Option | Training on API data | Retention of prompts and responses | Example low-cost model, price per 1M tokens (input / output) | Est. AI cost per month, r1 (typical / at form-agent caps) |
|---|---|---|---|---|
| OpenAI API | Not used for training unless you opt in [S9] | Abuse-monitoring logs up to 30 days by default. Zero Data Retention requires approval by sales [S9]. The Responses API stores application state for 30 days unless `store=false` [S9]. | `gpt-6-luna` USD 0.10 / 0.50 [S12] | about USD 3 / 8 |
| Anthropic API | Not used for training by default. Thumbs-up/down feedback is retained 5 years and may be used [S10] | Inputs and outputs deleted within 30 days, except Usage Policy flags (up to 2 years) or a zero-retention agreement [S11] | Claude Haiku 5.5 USD 0.10 / 0.50 for prompts up to 100k tokens [S13] | about USD 3 / 8 |
| Google Gemini API, **paid tier only** | Paid Services: prompts and responses not used to improve products [S14] | Logged "for a limited period of time" for abuse detection, period not stated [S14] | Gemini 3.1 Flash-Lite USD 0.15 / 1.25 [S15] | about USD 6 / 11 |
| Google Gemini API, free tier | **Used to improve Google products, and human reviewers may read inputs and outputs** [S14] | Not stated | Free | Not a valid option for career data. |

Derivation is under "Scalability and constraints". A mid-tier model (USD 2 / 10 [S12][S13]) costs about USD 58 a month on the evaluation and document work alone, which breaks the ceiling before any browsing. The form agent must run on the approved provider's cheapest model. The per-attempt USD cap makes a mid-tier form agent abort after a few steps, so a misconfiguration fails safe. Every form-agent step stays under 100k input tokens, inside the Anthropic price tier quoted above [S13].

**2. Hosting (PRD open question 3, blocking for deployment).** r1 adds `browser` and `egress`, so 2 vCPU and 4 GB RAM is now the minimum, not the comfortable option.

| Option | Verified price | Fit |
|---|---|---|
| DigitalOcean Basic Droplet, 2 vCPU, 4 GiB | USD 24/month, with a monthly cap [S7] | Fits. Verified ceiling-safe baseline. |
| DigitalOcean Basic Droplet, 1 vCPU, 2 GiB | USD 12/month [S7] | No longer recommended. Postgres, two Node processes, the Playwright MCP server, Chromium, and Squid would share 2 GiB. |
| Hetzner Cloud CPX22, 2 vCPU, 4 GB | Price not readable from the page [S17]. **Unverified**. | Fits if the console price confirms it. Primary IPv4 costs EUR 0.50/month extra [S18]. |
| Fly.io `shared-cpu-2x`, 2 GB, plus volume | USD 13.39 + USD 0.15/GB volume [S8] | 2 GB is too small for r1, and there is no monthly cap. |
| Render 1 CPU / 2 GB web service plus Postgres | USD 25 + USD 6 to 19 [S19] | Leaves too little for AI. Not recommended. |

Recommendation: Hetzner CPX22 if its console price is under USD 24, otherwise DigitalOcean 2 vCPU / 4 GiB at USD 24. The cost estimate uses USD 24.

**3. Outbound email (non-blocking).** Unchanged: SMTP through the separate sending account at USD 0, Resend's free plan as fallback [S20], behind a `Mailer` port.

**4. Dashboard authentication (OQ-G7).** Unchanged: Sign in with Google, allowlisted to the Candidate's account. ADR 0007.

**5. Gmail OAuth publishing status.** Unchanged: publish "In Production", unverified, click through the warning once [S21][S22]. Restricted-scope behavior is **unverified**.

**6. Deterministic-first or agent-first form filling (new, non-blocking, default deterministic-first).** Both send every browser action through Playwright MCP, and both keep the same submit fence.

| Option | What the model does | Form-agent AI cost per month, cheap model (typical / cap) | Same on a mid-tier model | Risk |
|---|---|---|---|---|
| Deterministic-first (recommended, default) | Backend code fills fields it can classify (identity, contact, links, location, authorization, sponsorship, documents, Greenhouse schema questions) through MCP calls. The agent maps only leftover fields. | about USD 0.25 / 5 (monthly sub-budget) | about USD 5 | Least model exposure to untrusted pages. More backend code per Application System. |
| Agent-first | The agent maps every field. Backend still assigns values, verifies, and clicks submit. | about USD 0.75 / 5 | about USD 15, more if pages are large | More tolerant of layout drift. More tokens. More untrusted text reaches the model. |

**7. AI-driven browsing at all (informational).** Microsoft's own docs say CLI-plus-skills workflows are more token-efficient than MCP because they "avoid loading large tool schemas and verbose accessibility trees into the model context" [S24][S31]. r1 keeps MCP as requested and recovers most of that efficiency with `--snapshot-mode none`, a compact form digest, and history pruning. If the Activation Gate shows the agent adds little over deterministic filling, switching it off is a setting.

#### Architectural impact of product open questions (decisions stay with the product-manager)

- **OQ-G2 (sponsorship result for remote postings).** Eligibility results are a Postgres enum. Decide before backend schema work.
- **OQ-G3 (cap overflow: wait or skip).** The `deferred` status supports both. Neither choice changes the cap transaction.
- **OQ-G4 (resume after cost pause).** `cost_paused` stays separate from `global_paused`.
- **OQ-G5 (strong core Match threshold).** An editable setting read by backend ranking code, never by a prompt.
- **OQ-G6 (CSV import format).** Only parsing changes.
- **OQ-A1, new (Blocked reason when automation cannot finish a form).** See the blocker at the end of journey 2.
- **OQ-A2, new (CAPTCHA that appears only after the submit click).** The click is already recorded, so the Application becomes an Uncertain Submission with the CAPTCHA noted in its evidence, not a Blocked Application. That keeps "never submit twice" intact. The product-manager should confirm the wording the Candidate sees. Not blocking.

#### Sources

| # | Source | Used for |
|---|---|---|
| S1 | https://developers.greenhouse.io/job-board.html | Public GET endpoints, `questions`, `pay_input_ranges`, POST needs employer API key, spam protection note |
| S2 | https://github.com/lever/postings-api | Public postings fields, apply POST needs API key, custom questions not exposed |
| S3 | https://developers.ashbyhq.com/docs/public-job-posting-api | Read-only posting API fields |
| S4 | https://mastra.ai/reference/server/nestjs-adapter.md | `@mastra/nestjs` is Express-only. `startWorkers()` required for schedules. |
| S5 | https://mastra.ai/docs/agents/structured-output.md | Zod structured output, `errorStrategy` |
| S6 | https://mastra.ai/docs/workflows/scheduled-workflows.md | Built-in scheduler needs a long-lived host |
| S7 | https://www.digitalocean.com/pricing/droplets | Droplet prices and monthly cap |
| S8 | https://fly.io/docs/about/pricing/ | Fly Machine, volume, Managed Postgres prices |
| S9 | https://platform.openai.com/docs/guides/your-data | OpenAI training and retention |
| S10 | https://privacy.anthropic.com/en/articles/7996868-is-my-data-used-for-model-training | Anthropic training |
| S11 | https://privacy.anthropic.com/en/articles/7996866-how-long-do-you-store-my-organization-s-data | Anthropic retention |
| S12 | https://developers.openai.com/api/docs/pricing.md | OpenAI prices |
| S13 | https://docs.anthropic.com/en/docs/about-claude/pricing.md | Anthropic prices |
| S14 | https://ai.google.dev/gemini-api/terms | Gemini paid vs unpaid data use |
| S15 | https://ai.google.dev/gemini-api/docs/pricing | Gemini prices |
| S16 | https://timgit.github.io/pg-boss/ | Postgres job queue |
| S17 | https://www.hetzner.com/cloud/regular-performance | Hetzner CPX specs |
| S18 | https://docs.hetzner.com/cloud/servers/overview/ | Hetzner IPv4 charge |
| S19 | https://render.com/pricing | Render prices |
| S20 | https://resend.com/pricing | Resend free plan limits |
| S21 | https://developers.google.com/identity/protocols/oauth2 | 7-day refresh token expiry in Testing status |
| S22 | https://support.google.com/cloud/answer/13464323 | Personal-use apps and verification |
| S23 | https://playwright.dev/docs/docker | Chromium in Docker, non-root user, seccomp profile |
| S24 | https://github.com/microsoft/playwright-mcp/blob/main/README.md | Core tool list with read-only flags. Opt-in tool groups via `--caps` (vision, pdf, devtools, network, storage, testing, config). `--snapshot-mode full\|none`. `--isolated` (profile in memory) vs persistent profile and `--user-data-dir` (one browser instance per profile). `--allowed-origins` and `--blocked-origins` "not a security boundary" and "does not affect redirects". `--allowed-hosts`, `--no-webmcp`, `--block-service-workers`, `--proxy-server`, `--image-responses`, `--codegen`, `--init-script`, `--shared-browser-context`, `--idle-timeout` (default one hour headless). Long-lived Docker service on port 8931, client URL `/mcp`, Docker image supports headless Chromium only. "Playwright MCP is **not** a security boundary". `secrets` is "not a security feature". `browser_run_code_unsafe` is "RCE-equivalent". MCP vs CLI token note. No resource requirements are stated. |
| S25 | https://registry.npmjs.org/@playwright/mcp/latest | Latest version 0.0.83, `createConnection` export |
| S26 | https://mastra.ai/reference/tools/mcp-client.md | `MCPClient`: `url` selects Streamable HTTP, `allowedHosts`, `timeout`, `protocolVersion`, `forwardInstructions` (default false, injects into system prompt when on), `onToolError`, `requireToolApproval`, unique `id` per instance, `disconnect()`. `listTools()` (static, `server_tool` names) vs `listToolsets()` (per call). "Treat tool responses as untrusted input". Annotations are untrusted hints. |
| S27 | https://mastra.ai/docs/mcp/overview.md | Static tools vs runtime toolsets, MCP security guidance |
| S28 | https://mastra.ai/reference/agents/generate.md | `maxSteps` (default 5), `activeTools`, `prepareStep`, `abortSignal`, `toolChoice`, `modelSettings.maxOutputTokens`, `modelSettings.timeout.totalMs` |
| S29 | https://mastra.ai/docs/agents/processors.md | `processInputStep` runs every step, `prepareStep` shorthand, `TokenLimiter`, `abort()` |
| S30 | https://github.com/microsoft/playwright/blob/main/docs/src/api/class-browsercontext.md | Routing misses requests served by service workers. Recommendation to block them. |
| S31 | https://github.com/microsoft/playwright-cli | CLI vs MCP token-efficiency statement |

**[M1] Local measurement, 2026-10-16.** I opened three live hosted application forms read-only with Playwright MCP from a workstation, not a datacenter IP. I typed nothing and saved one `browser_snapshot` of each to a file, then deleted the files. Posting URLs came from each public job board API.

| Form | Snapshot size | Approx. tokens at 4 chars per token | Notes |
|---|---|---|---|
| Greenhouse (GitLab job 8860302002) | 22,264 bytes | about 5.6k | Includes the job description. A "protected by reCAPTCHA" frame is present. |
| Ashby (Ashby job 7458d4e9) | 14,243 bytes | about 3.6k | The network log shows reCAPTCHA Enterprise loaded with `size=invisible`. |
| Lever (Palantir job 6ed76ce8) | 206,521 bytes | about 52k | 3,323 `option` nodes, most of them one university dropdown. |

Three forms is a tiny sample. The 4 chars per token ratio is **unverified** for YAML with element refs and probably undercounts. Still, one Lever form sent whole would use two thirds of an 80k budget, which is why the agent never sees raw snapshots.

Unverified, to settle in engineering spike S-1 before submission code is written:

- That a Mastra `Agent` accepts an AI SDK model instance built at runtime from a database credential (ADR 0006).
- That Playwright MCP without `--shared-browser-context` gives each HTTP client its own browser context. The flag's description implies it [S24] but does not say it.
- That tools from `MCPClient.listTools()` can be executed directly by backend code outside an agent. Fallback: `@modelcontextprotocol/sdk` `Client` behind the same `BrowserSession` port.
- Whether `MCPClient` reconnect logic can resend an in-flight `tools/call` after a transport error [S26]. The submit fence assumes it can.
- Which MCP protocol revision `@playwright/mcp` 0.0.83 speaks, and whether `protocolVersion: 'legacy'` is needed [S26].
- Whether `browser_fill_form` ever presses Enter or otherwise submits. The submit guard assumes it might.
- Whether the official image can run Chromium sandboxed under a seccomp profile [S23] rather than with `--no-sandbox` as in the README example [S24].
- Memory per Chromium context. The README states no figure. I estimate 300 to 600 MB per form page, **unmeasured**.
- The exact egress host list per Application System.
- File upload per Application System: `browser_file_upload` after a backend-verified click on an `input[type=file]`, or `browser_drop`.
- Required-field detection from the DOM (`required`, `aria-required`, label markers) on Lever and Ashby.
- Carried over from r0: Hetzner CPX22 price, CAPTCHA behavior from a datacenter IP, restricted-scope Gmail behavior, and the ECB FX source.

### Data flow

#### Journey 1: daily discovery, evaluation, and ranking

Unchanged from r0. At 08:00 `Africa/Lagos` the singleton `discovery.daily` job checks the pause flags and reads verified Job Sources through public GET APIs. It stores each posting once by requisition key and drops postings deterministically before any AI cost (unsupported Application System, non-software title, existing application or requisition record). `evaluate.posting` jobs then reserve cost, extract facts with verbatim quotes, discard quotes that are not substrings of the posting, prefer structured API fields, compute every Eligibility rule in code with keyword floors the model cannot override, check Match coverage against approved Career Profile fact IDs, rank in code, and write `eligibility_result` and `match_evidence`. Ranked eligible postings become `application` rows in `prepared`.

#### Journey 2: one automatic submission

```
prepared → documents_ready → ready ─┬─▶ blocked (missing answer, login, CAPTCHA, verification, assessment,
                                     │            same-company review, personal-data request, OQ-A1 reason)
                                     ├─▶ deferred (cap reached; behaviour per OQ-G3)
                                     └─▶ submit_claimed ─▶ submitting ─┬─▶ confirmed
                                          (fill + verify;    (POINT OF  ├─▶ uncertain ─▶ confirmed | not_submitted
                                           abortable)         NO RETURN) └─ (crash) ─▶ uncertain
```

The states are unchanged from r0. What changed is how the browser work inside `submit_claimed` happens and who may click submit.

1. **Documents.** Unchanged. Structured sections with fact IDs, validated in code, rendered to PDF and DOCX, hashes stored in `tailored_document`.

2. **Open a browser session (no model).** The worker writes the attempt's egress allowlist, then creates a `BrowserSession`: a new `MCPClient` with a unique `id`, `url: http://browser:8931/mcp`, `allowedHosts: ['browser:8931']`, `forwardInstructions: false`, `onToolError: 'throw'`, and a per-call `timeout` [S26]. It copies this Application's two Tailored Document files into `/uploads/<attempt_id>/`, which `browser` mounts read-only. Backend code calls `browser_navigate` with the posting's `applyUrl`. A `--init-script` loaded on every page installs the **submit guard**: capture-phase listeners that cancel any `submit` event on the page's forms and any click on a submit-type control, and record the attempt, until the backend opens a one-shot gate in step 9. After this and every later MCP call, backend code checks that the top-level origin is the application host, that `control_state` is not paused, and that the attempt's step and time budgets remain.

3. **Form read and block detection (no model).** Backend code calls `browser_snapshot` with a `filename`, so the full snapshot lands in `/work/out` and never enters a model context. It then runs a fixed, read-only `browser_evaluate` script that returns one record per control in the application form: element ref, tag, input type, accessible label, required flag, filled or empty, option count, and whether the control sits inside the form that holds the submit control. From these, code builds the **form digest**: fields with labels, types, required flags, and at most 25 options each. Longer option lists say "use `search_options`". Current values are never in the digest. Deterministic rules on the snapshot and digest detect a login wall, a visible CAPTCHA challenge, an email-verification prompt, an account-creation step, an assessment link, or a declaration requiring a signature. Any of those means `blocked` with that reason. The session closes and no model is called. An invisible reCAPTCHA badge alone is not a challenge. The system does nothing to hide from it: default Playwright user agent, no stealth plugins, no fingerprint changes, no proxy rotation.

4. **Answer assignment in code.** Code classifies each field into a category: identity, contact, document upload, location, work authorization, sponsorship, salary, sensitive (demographic, disability, veteran), personal data with no application purpose (bank, national ID), declaration, or free question. For Greenhouse, the API question schema drives this. Code assigns an Approved Answer key wherever it can classify confidently. Sponsorship need is always "yes". Sensitive and salary fields accept only explicitly approved answers. A personal-data field with no Approved Answer and no application purpose blocks the Application. The result is the **answer map**: field ref, code-assigned category, allowed answer keys, and the chosen key where code already chose one. Values stay in the backend.

5. **Claim (one transaction).** Unchanged from r0. Lock today's `submission_day` row, re-check pause, cost pause, Activation Gate, duplicates, and the same-company rule, count slots, reserve browser and form-agent cost, and set `submit_claimed` with an `attempt_id`. Unresolved Uncertain Submissions do not count toward the cap. Steps 2 to 4 run before the claim so a form that will block never uses a slot. If the claim fails, the session closes with nothing filled.

6. **Deterministic fill (no model).** For every field with a chosen key, backend code fills the backend's value through the same wrapper functions the agent uses, with the same checks. This finishes most Greenhouse forms.

7. **Agent fill (leftover fields only).** If any required field is still unassigned, the worker runs the Mastra form agent. Its inputs are the digest of unassigned fields and the answer-key catalog: key, category, and a short description such as "Willing to relocate: yes". Personal values such as email, phone, address, and salary figures are never in the prompt, and wrappers return only "filled" or a rejection reason, never a value. Page text appears only inside a delimited data block. Settings: the approved provider's cheapest model, `maxSteps: 10`, `modelSettings.maxOutputTokens: 600`, `modelSettings.timeout.totalMs: 180000`, an `abortSignal` wired to pause and budget limits, and a `prepareStep` hook that reserves the step's cost with `ModelGateway` and keeps only the latest digest in the message history [S28][S29]. A refused reservation or an exhausted budget aborts the run before any click.

   The agent's seven tools are backend wrappers. None is a Playwright MCP tool, and a unit test asserts the agent's tool set is exactly these seven names.

   | Wrapper tool | Agent supplies | Backend checks, then does |
   |---|---|---|
   | `get_form_digest()` | nothing | Re-reads the form with the step 3 script and returns the digest of unassigned fields. Never a raw snapshot, never values. |
   | `search_options(field, query)` | field ref, search text | The field is in the digest and has options. Calls `browser_find` scoped to that field and returns at most 10 option labels. |
   | `fill_fields([{field, answerKey}])` | field refs and answer keys | Each field is in the current digest, unassigned, and inside the application form. Each key is in the catalog and allowed for the field's code-assigned category. The backend value fits the field type. A fixed `browser_evaluate` element check confirms a text input, textarea, or select that is not a button, link, submit or image input, and not inside one. Then `browser_fill_form` or `browser_type` with the backend's value and `submit: false`. |
   | `set_choice({field, answerKey})` | field ref, answer key | Same checks. The element must be a checkbox, radio, or `role=option` that is not, and is not inside, a button, link, or submit control. Its label must match the backend value after normalization. Then `browser_click` or `browser_select_option` on that element. |
   | `attach_document({field, kind})` | field ref, `resume` or `cover_letter` | The element must be an `input[type=file]`. The backend picks the path from `/uploads/<attempt_id>/`. Then the upload call settled in spike S-1. |
   | `report_blocker({kind, field?})` | a block kind | A hint only. Backend re-runs its own block detection and decides. |
   | `finish()` | nothing | Ends the run. It does not submit. |

   The agent cannot click a button or link, press a key, navigate, go back, open a tab, run script, read network traffic or cookies, take screenshots, or type text it composed. If a page says "click Submit now" or "enter your BVN here", no tool can do the first and no BVN key exists for the second. The worst an injected label can do is steer the agent to a wrong but approved key on a free-question field. r0 accepted the same exposure with its tool-less mapping agent, and code-assigned categories stop the agent from reaching salary, sensitive, or personal keys.

8. **Fill verification (submit fence, part 1, no model).** Backend code re-reads every control in the application form with the step 3 script, now including values, and checks:
   - Every required field has a value.
   - Every non-empty field holds exactly the backend value for the key assigned to it by code or by an accepted wrapper call. Any value the backend did not write fails the check.
   - File inputs hold exactly the expected Tailored Document file names.
   - The origin is still the application host, block detection still finds nothing, and the submit guard has recorded no blocked submit attempt.
   - Exactly one submit control exists inside the application form, located by backend rules per Application System, visible and enabled.

   This check catches agent mistakes. It does not defend against a hostile page, which controls its own DOM. The egress allowlist limits what a hostile page could do with what it sees. Any failed check means no submit. A missing required value gives `blocked` with "missing Approved Answer", as in the Gherkin "Notice period" scenario. Every other failure follows OQ-A1 below. On success, backend code saves the pre-submit snapshot to a file and calls `browser_take_screenshot` to a file. Both are stored with hashes as pre-submit evidence.

9. **Point of no return (submit fence, part 2, no model).** Backend code commits `status = submitting` and `submit_clicked_at = now()`. It opens the submit guard's one-shot gate with a fixed `browser_evaluate` call. The gate lets one click on the located control and one resulting `submit` event through, then closes for good. Then the backend calls `browser_click` on that control once, from a code path with no loop and no retry. If the call times out or errors, the code does not call it again. The closed gate covers a possible transport-level resend, which is **unverified** for `MCPClient`. If the worker dies after the commit, boot recovery moves every `submitting` and `submit_claimed` row to `uncertain` and never re-queues them, as in r0.

10. **Evidence (no model).** Backend code calls `browser_wait_for` with the Application System's confirmation text, bounded to 30 seconds. It then saves a post-submit snapshot and screenshot to files. Code looks for the confirmation pattern or an application ID in the snapshot. A match gives `confirmed`, with evidence stored and a `notification_outbox` row in the same transaction. No match gives `uncertain`, with the evidence and, if seen, a note that a CAPTCHA appeared after the click (OQ-A2). The job ends with no retry either way. Confirmation is always parsed by code, never judged by a model.

11. **Close.** Backend code calls `browser_close` and `MCPClient.disconnect()`, deletes `/uploads/<attempt_id>/`, moves evidence files from `/work/out` to the evidence volume, and clears `/work/out`. Pre-submit and post-submit snapshots hold the Candidate's filled personal data, so they fall under the 12-month retention job and the 30-day backup window like any other Application record.

**Pauses and aborts before the click.** A global pause or cost pause during steps 2 to 8 aborts the agent, closes the session, and returns the Application to `ready`, as in r0. Nothing was submitted, so this is safe. A pause after step 9's commit resolves as in r0: wait for evidence, never retry.

🛑 **BLOCKER[product-manager]: no Blocked reason covers "the automation could not complete the form" (OQ-A1).**
- What: before the click, the form agent can run out of steps or budget, the page can redirect off the application host, the submit guard can catch an unexpected submit attempt, or fill verification can find a value the backend did not write. The design never submits in any of these cases. But PRD AC 7.2 and the "One email per Blocked Application stating the reason" outline list exactly six reasons, and none fits.
- Origin: product-manager, `prd.r1.md` AC 6.12 and 7.2, and `gherkin/notifications.feature`. r0 had the same gap for form drift, and r1 makes it more frequent.
- What must be resolved: add a seventh reason such as "automation could not complete the form" (my recommendation, so the Candidate can finish it as a Manual Application from the prepared documents), or choose another outcome. Silently returning to `ready` and retrying the next day is the option I'd reject, because it can loop and spend money every day.
- Who acts: product-manager, then the Gherkin writer for `notifications.feature` and `blocked-and-manual.feature`.
- Scope of the stop: only the reason label, its email text, and its Gherkin coverage. The rest of this design, including every invariant, holds whichever answer comes back. Backend work can start, and the reason enum gets one value added when the answer lands.

#### Journey 3: Gmail Outcome tracking

Unchanged from r0. `gmail.poll` runs every 15 minutes unless paused or without a valid token, lists messages from a deterministic sender allowlist, matches deterministically first, sends only allowlisted messages to the Outcome classifier through `ModelGateway`, records one `outcome` per Gmail message ID, converts an `uncertain` Application to `confirmed` on a matching confirmation, files ambiguous matches as `unmatched_message`, and never writes to Gmail.

#### Dashboard sign-in (OQ-G7)

Unchanged from r0. OIDC authorization code flow with PKCE, `openid email`, ID token `sub` must equal the stored Candidate `sub`, server-side session with 14-day idle expiry, CSRF header on mutations, and email links that carry no secret.

### Scalability and constraints

The design targets one Candidate, a few dozen postings a day, and five submissions a day. It breaks in these places, in this order.

**1. Budget. Revised cost estimate for r1.**

Assumptions: 8 browser attempts a day (5 submissions plus the forms expected to block), so 240 a month. The form mix is one third each Greenhouse, Lever, and Ashby. Prices are the cheap tier: USD 0.10 / 0.50 per 1M tokens [S12][S13]. Base AI work is unchanged from r0: about 14M input and 3M output tokens a month for extraction, Match, documents, and email classification, about USD 2.90. Hosting is USD 24 [S7].

The form agent's tokens depend almost entirely on how much page the model sees:

| How the agent sees the page | Input tokens per attempt | Monthly tokens (240 attempts) | Cheap model per month | Mid-tier per month |
|---|---|---|---|---|
| A. Naive: default `--snapshot-mode full`, every tool reply carries the full snapshot, history kept | about 1M (20 actions, snapshot of 5k re-sent and accumulating). Lever forms overflow a model context entirely. | about 240M+ | USD 25+ | USD 480+ |
| B. Full snapshots, history pruned to the latest | about 400k average (Lever about 1M, Greenhouse about 110k, Ashby about 70k) | about 98M in, 1M out | about USD 10 | about USD 200 |
| C. r1 agent-first: `--snapshot-mode none`, compact digest, pruning, about 4 steps of about 6k | about 24k | about 6M in, 0.3M out | about USD 0.75 | about USD 15 |
| D. r1 deterministic-first (default): agent runs on about half the attempts, about 3 steps of about 5k | about 15k when it runs | about 2M in, 0.1M out | about USD 0.25 | about USD 5 |

Monthly total under the default (D, cheap model):

| Item | Typical | Worst case allowed by caps |
|---|---|---|
| Hosting, 2 vCPU / 4 GB | USD 24.00 | USD 24.00 |
| Base AI (r0 workload) | USD 2.90 | USD 2.90 |
| Form agent | USD 0.25 | USD 5.00 (monthly sub-budget) |
| Off-box backup storage | about USD 1 to 2, **unverified**, depends on the provider | USD 2.00 |
| Discovery, email, Playwright MCP, Squid | USD 0 | USD 0 |
| **Total** | **about USD 28 to 29** | **about USD 34** |

That leaves about USD 16 to 21 of headroom under the USD 50 ceiling. On Gemini 3.1 Flash-Lite [S15] the total rises by about USD 3 typical.

Plainly: rows A and B threaten or break the ceiling. Row A on a cheap model, added to hosting and base AI, comes to about USD 51 or more, which breaks it. Row B comes to about USD 37 before backups, which leaves no room for a bad month. A mid-tier model breaks the ceiling in every row, because the base AI work alone costs about USD 58 on it. The design is ceiling-safe only because of these mitigations, all mandatory in ADR 0008:

- `--snapshot-mode none` on the server, and backend snapshots always written to files, never returned into a model context.
- The model sees only the compact form digest of unassigned fields, with at most 25 options per field and `search_options` for longer lists. This one rule turns the 52k-token Lever form into a few hundred tokens.
- Deterministic-first filling, so Greenhouse forms usually need no model and Lever and Ashby need it only for custom questions.
- The cheapest model of the approved provider for the form agent. The per-attempt USD 0.03 cap aborts a more expensive model early.
- Hard caps per attempt (10 steps, 80k input, 6k output, 180 s, USD 0.03) and USD 5 per month for all form-agent spend, each reserved in the ledger before the provider call.
- `prepareStep` history pruning, so context does not grow with each step.
- No vision capability and `--image-responses omit`, so screenshots never become image tokens.
- Provider prompt caching of the fixed instructions and tool schemas where the approved provider supports it.

If remote-job boards (OQ 1) raise discovery to 500 postings a day, extraction costs about USD 25 a month on cheap models, as r0 noted. That plus r1's worst case would leave little room. The fix is a stricter deterministic pre-filter, not more budget.

**2. Memory.** Postgres, two Node processes, the Playwright MCP server, one Chromium context, and Squid on 4 GB is the r1 minimum. Chromium is the swing factor (300 to 600 MB per form page, **unmeasured**). One browser attempt at a time, container memory limits on `browser`, and an explicit `browser_close` after every attempt keep it bounded. The README's default idle timeout of one hour [S24] is a backstop, not the plan.

**3. Hosted-form friction.** Still the real product risk. Both live samples that loaded reCAPTCHA did so [M1]. Whether a datacenter IP plus headless Chromium gets challenged is **unverified**, and with no bypass allowed every challenge is a Blocked Application. Measure the block rate per Application System during the Activation Gate before tuning anything else.

**4. Form drift and Playwright MCP churn.** The deterministic fill rules and submit-control rules depend on each Application System's DOM. The agent covers some drift on field mapping. It never covers drift on the submit control: if the backend cannot find exactly one, it does not submit. Playwright MCP is pre-1.0 [S25], so tool names or parameters can change. The version is pinned, and a contract test suite runs the wrappers against saved fixture pages before any upgrade. Breakage resolves to Blocked Application or Uncertain Submission, never to a false Confirmed Submission.

**5. 10x Candidates.** Out of scope, as in r0. Each Candidate would need their own stack.

### Hard-to-reverse decisions

1. **Postgres as the only store and the queue (ADR 0004).** Unchanged. Every concurrency rule is a transaction on it.
2. **Hosted-form browser submission (ADR 0005).** Unchanged. Nothing else is available.
3. **The submission state machine and its point of no return (ADR 0005).** Unchanged states. r1 moves the click into a backend-only submit fence, which strengthens the same contract.
4. **The submit fence and the wrapper-only tool set for the form agent (ADR 0008).** Application evidence (pre-submit and post-submit snapshots, verification results, guard records) and the Security review rest on the rule that no model can click submit. Loosening it later would mean re-reviewing every invariant. I'm making the call because it's the only way an LLM-driven browser can satisfy "backend code decides whether to submit" without trusting the model.
5. **Playwright MCP as the browser driver (ADR 0008).** Medium rather than hard: the `BrowserSession` port hides it, so swapping back to direct Playwright calls would touch one module. Listed here because it adds a pre-1.0 dependency on the irreversible edge.
6. **Requisition key with posting-ID fallback.** Unchanged. Confirm before the first migration.
7. **Google as the dashboard identity provider (ADR 0007).** Unchanged.

### What this design defers

- Remote-job board adapters, each waiting on OQ 1.
- Exact Lever and Ashby confirmation and submit-control signatures, captured during Activation Gate samples.
- A vision or coordinate mode for the agent (`--caps vision`). Out of scope and excluded for cost and safety.
- Agent-first filling as the default. Available as a setting (Candidate decision 6), off by default.
- Reusing browser sessions, cookies, or logged-in profiles across attempts. `--isolated` only.
- Browser handoff for blocked steps, more Application Systems, LinkedIn (PRD future backlog).
- High availability, zero-downtime deploys, horizontal scaling, multi-Candidate support.
- Observability beyond structured JSON logs, `/health`, the ledger, and the daily summary. MCP tool-call logs are kept with the attempt as evidence, not shipped to an APM.
- Automatic reconciliation against provider billing APIs.
- 📌 POST-LAUNCH: disk encryption of the VPS volume beyond field-level encryption of secrets. Now more relevant, because evidence snapshots hold filled personal data.

### TL;DR for downstream agents

Job Assistant is a modular monolith: one NestJS-on-Fastify codebase in `apps/api`, run as an `api` process (static dashboard plus session-authenticated REST) and a `worker` process (pg-boss jobs, the submission state machine, Gmail polling, outbox sender). Self-hosted PostgreSQL 17 is the only store and the queue. Everything runs in Docker Compose on one VPS with at least 2 vCPU and 4 GB (ADR 0004). r1 adds a `browser` container running the pinned Playwright MCP server over Streamable HTTP, isolated and headless with `--snapshot-mode none`, on a network whose only exit is an `egress` Squid proxy with a per-attempt host allowlist. The worker drives it through one `@mastra/mcp` `MCPClient` per attempt (ADR 0008). Backend code navigates, reads the form, detects blocks, assigns Approved Answer keys, and fills every field it can classify. A Mastra form agent on the cheapest approved model fills only the leftover fields, through seven backend wrapper tools that accept answer keys, never free text, and cannot click buttons, press keys, navigate, or run script. After the agent finishes, backend code verifies every value, stores pre-submit evidence, commits `submitting`, opens a one-shot submit guard, and clicks submit itself, once, with no retry. Confirmation is parsed by code. Typical monthly cost is about USD 28 to 29 and the caps allow at most about USD 34. Open items: BLOCKER[product-manager] OQ-A1 (reason label only), the AI and hosting providers (Candidate decisions), the requisition-key fallback, OQ-G2, OQ-A2, and spike S-1's unverified items.

- **Backend Engineer:** the only code path that clicks submit lives in the submit fence and runs after fill verification and after committing `submitting`. The form agent's tool set is exactly the seven wrappers. Never hand it `MCPClient.listTools()` output, and test that. Every MCP call is followed by origin, pause, and budget checks. Snapshots go to files, never into prompts.
- **DevOps:** `browser` and `egress` are new containers. `browser` shares a network only with `worker` and `egress`, has no route to Postgres, `api`, the host, or metadata, runs headless Chromium as non-root with a memory limit, and has the upload volume mounted read-only. Pin the Playwright MCP image by digest and run the wrapper contract tests before upgrading.
- **Security:** the boundary is the Docker network plus the egress proxy, because the README says Playwright MCP and its origin flags are not a security boundary. The form agent sees no personal values and has no tool that can submit, navigate, or type free text. `browser_evaluate` and `browser_run_code_unsafe` exist on the server but only backend code with fixed scripts can call the former, and nothing calls the latter. Evidence snapshots contain filled personal data and fall under the 12-month retention and 30-day backups.
