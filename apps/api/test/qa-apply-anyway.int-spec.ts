import { randomUUID } from "node:crypto"
import { mkdtemp, rm } from "node:fs/promises"
import { tmpdir } from "node:os"
import { join } from "node:path"

import type { INestApplication } from "@nestjs/common"
import { apiErrorResponseSchema, createApplicationResponseSchema, submissionStatusSchema } from "@eve/contracts"
import { sql } from "kysely"
import { afterAll, beforeAll, beforeEach, describe, expect, it } from "vitest"

import * as applyAnyway from "../src/db/migrations/0025-apply-anyway.js"
import type { JobPostingStatus } from "../src/db/schema.js"
import { SubmissionService } from "../src/submission/submission.service.js"
import { Browser } from "./support/browser.js"
import { insertPostingFor, setStateWhere } from "./support/candidate-posting.js"
import { FakeAtsForms, STANDARD_FORM } from "./support/fake-ats-form.js"
import { FakeGoogle } from "./support/fake-google.js"
import { asOperator } from "./support/operator-scope.js"
import { type TestDatabase, startMigratedDatabase } from "./support/postgres.js"
import { type SignedInCandidate, signInCandidate } from "./support/signed-in.js"
import { TEST_CLIENT_ID, TEST_CLIENT_SECRET, createTestApp, markStorageMigratedSync } from "./support/test-app.js"
import { TestClock } from "./support/test-clock.js"

/**
 * QA gate (apply anyway, PR #55, candidate c24d4f1). QA-authored, independent of
 * the implementation. api-contract.md v1.23.0 "Apply anyway" against the real
 * api app and Postgres; the browser is the in-process fake ATS form.
 * Covers what the PR's own tests leave out: the remaining refusal statuses,
 * a hidden skipped posting, a queued override that becomes hidden, status
 * moves of an override's posting, the daily cap, pause, gate, duplicate and
 * same-company rules on overrides, the daily run, "anyway" on a posting that
 * already has an Application, and the migration's effect on existing rows.
 */
let database: TestDatabase
let google: FakeGoogle
let app: INestApplication
let browser: Browser
let candidate: SignedInCandidate
let storage: string
const forms = new FakeAtsForms()
const clock = new TestClock("2026-10-20T09:00:00.000Z")
const APPLY_HOST = "boards.greenhouse.io"

beforeAll(async () => {
  storage = await mkdtemp(join(tmpdir(), "ja-qa-anyway-"))
  markStorageMigratedSync(storage)
  database = await startMigratedDatabase()
  google = await FakeGoogle.create(TEST_CLIENT_ID, TEST_CLIENT_SECRET)
  google.listen()
  app = await createTestApp({ databaseUrl: database.url, clock, config: { candidateStorageDir: storage }, formSessions: forms, questionSchemas: forms.questionSchemas })
  browser = new Browser(app, google)
  candidate = await signInCandidate(browser)
})

beforeEach(async () => {
  clock.set("2026-10-20T09:00:00.000Z")
  for (const table of ["notification_outbox", "submission_event", "tailored_document", "application", "eligibility_result", "candidate_posting", "job_posting", "existing_application", "submission_day"] as const) {
    await database.db.deleteFrom(table).execute()
  }
  await database.db.updateTable("activation_state").set({ gate_passed_at: null, automatic_enabled: false, existing_applications_completed_at: null }).execute()
  await database.db.updateTable("control_state").set({ global_paused: false, cost_paused: false }).execute()
  await database.db.updateTable("candidate_contact").set({ full_name: "Ada Okafor", lines: JSON.stringify(["Lagos, Nigeria", "ada@example.com", "+234 800 000 0000"]) }).execute()
  forms.use({ host: APPLY_HOST, controls: STANDARD_FORM })
})

afterAll(async () => {
  await app?.close()
  google?.close()
  await database?.stop()
  await rm(storage, { recursive: true, force: true })
})

const service = () => asOperator(app, app.get(SubmissionService))
const row = (id: string) => database.db.selectFrom("application").selectAll().where("id", "=", id).executeTakeFirstOrThrow()
const passGate = () => database.db.updateTable("activation_state").set({ gate_passed_at: new Date("2026-10-19T12:00:00Z"), automatic_enabled: true, existing_applications_completed_at: new Date() }).execute()

/** A visible automatic Greenhouse posting held by the Operator with `status`. */
async function posting(company: string, status: JobPostingStatus, requisition = `R-${randomUUID().slice(0, 6)}`) {
  const id = randomUUID()
  const url = `https://${APPLY_HOST}/${company.toLowerCase().replace(/\W+/g, "")}/jobs/${requisition}`
  await insertPostingFor(database.db, database.operatorId, {
    id,
    application_url: url,
    requisition_id: requisition,
    apply_url: url,
    application_system: "greenhouse",
    apply_mode: "automatic",
    origin: "employer_board",
    employer_board_id: null,
    remote_board_key: null,
    attribution_name: null,
    attribution_url: null,
    title: "Senior Frontend Engineer",
    company,
    posting_text: "Remote, open to candidates in Nigeria.",
    status,
    // r-AA (D1, D2): the fixture's skip and exclusion are overridable (weak Match; Industry only).
    skip_reason: status === "skipped" ? "weak_core_match" : status === "excluded" ? "violated_rule" : null,
    skip_detail: status === "excluded" ? "industry" : null,
    evaluation_failure: status === "evaluation_failed" ? "provider_error" : null,
    role_family: "senior_frontend",
    discovered_at: new Date(),
    evaluated_at: new Date(),
  })
  if (status === "excluded") {
    const rules = ["location", "sponsorship", "pay", "hours", "industry"].map((rule) => ({ rule, result: rule === "industry" ? "violated" : "met", quote: null }))
    await database.db
      .insertInto("eligibility_result")
      .values({ candidate_id: database.operatorId, job_posting_id: id, arrangement: "remote", relocation_country: null, employment_type: "direct", rules: JSON.stringify(rules), eligible: false, normalized_monthly_max_usd: null, fx_rate_date: null, evaluated_at: new Date() })
      .execute()
  }
  return { id, url, requisition }
}

async function expectStatus(response: ReturnType<typeof create>, status: number) {
  const done = await response
  expect(done.status).toBe(status)
  return done
}

/** r-AA (AA-2.1): the acknowledgement the dialog sends, read from the posting detail's `applyAnyway` when offered. */
async function create(jobPostingId: string) {
  const detail = await candidate.get(`/v1/job-postings/${jobPostingId}`)
  const decision = detail.status === 200 ? detail.body.applyAnyway?.decision : undefined
  return candidate.post("/v1/applications").send(decision ? { jobPostingId, acknowledgement: { confirmed: true, decision } } : { jobPostingId })
}

/** Through the real route; then documents ready and queued, as generation and the queue route leave it. */
async function queuedVia(company: string, status: JobPostingStatus) {
  const p = await posting(company, status)
  const response = await create(p.id)
  expect(response.status).toBe(201)
  const id = createApplicationResponseSchema.parse(response.body).application.id
  for (const kind of ["resume", "cover_letter"] as const) {
    await database.db
      .insertInto("tailored_document")
      .values({ candidate_id: database.operatorId, id: randomUUID(), application_id: id, kind, career_profile_version: 1, content: "{}", pdf_storage_name: `${randomUUID()}.pdf`, docx_storage_name: `${randomUUID()}.docx`, pdf_sha256: "x", docx_sha256: "x", created_at: new Date() })
      .execute()
  }
  await database.db.updateTable("application").set({ state: "documents_ready", career_profile_version: 1, submission_state: "queued", submission_kind: "automatic" }).where("id", "=", id).execute()
  return { id, postingId: p.id, url: p.url, requisition: p.requisition }
}

const setStatus = (postingId: string, status: JobPostingStatus, skipReason: string | null = null) =>
  setStateWhere(database.db, database.operatorId, { column: "id", value: postingId }, { status, skip_reason: skipReason, evaluation_failure: status === "evaluation_failed" ? "provider_error" : null })
const hide = (postingId: string) => database.db.updateTable("job_posting").set({ posted_at: new Date("2026-08-01T09:00:00Z") }).where("id", "=", postingId).execute()

describe("POST /v1/applications: which statuses are refused (contract v1.23.0)", () => {
  it.each(["checking", "waiting_to_be_checked", "evaluation_failed"] as const)("a visible %s posting is 409 application_not_eligible with the v1.23.0 message and creates nothing", async (status) => {
    const p = await posting("Refused Co", status)
    const response = await create(p.id)
    expect(response.status).toBe(409)
    expect(apiErrorResponseSchema.parse(response.body).error).toEqual({
      code: "application_not_eligible",
      message: "This Job Posting is still being checked or couldn't be checked, so it can't become an Application yet.",
    })
    expect(await database.db.selectFrom("application").select("id").where("job_posting_id", "=", p.id).execute()).toEqual([])
  })

  it("a visible not_checked posting is refused too (status not named in the contract's list)", async () => {
    const p = await posting("Not Checked Co", "not_checked")
    const response = await create(p.id)
    expect(response.status).toBe(409)
    expect(apiErrorResponseSchema.parse(response.body).error.code).toBe("application_not_eligible")
  })

  it.each(["skipped", "excluded"] as const)("a hidden %s posting is 409 posting_hidden before the status check; no override is created", async (status) => {
    const p = await posting("Hidden Co", status)
    await hide(p.id)
    const response = await create(p.id)
    expect(response.status).toBe(409)
    expect(apiErrorResponseSchema.parse(response.body).error.code).toBe("posting_hidden")
    expect(await database.db.selectFrom("application").select("id").where("job_posting_id", "=", p.id).execute()).toEqual([])
  })

  it("a second create on a skipped posting returns the first override (200, created false), still one Application", async () => {
    const p = await posting("Twice Co", "skipped")
    const first = createApplicationResponseSchema.parse((await expectStatus(create(p.id), 201)).body)
    const second = createApplicationResponseSchema.parse((await expectStatus(create(p.id), 200)).body)
    expect(second).toMatchObject({ created: false, application: { id: first.application.id } })
    expect(await database.db.selectFrom("application").select("id").where("job_posting_id", "=", p.id).execute()).toHaveLength(1)
  })
})

describe("'Prepare documents anyway' on a posting that already has an Application", () => {
  // r-AA (AA-6.1, D6, apply-anyway.feature:1046, :1064) supersedes the v1.23.0 observation that "anyway" left the
  // existing Application unmarked: it is now marked with the decision and then sent while the decision matches.
  it("an Application created while ranked is marked as an override after the posting is skipped and 'anyway' is pressed; it is then submitted", async () => {
    await passGate()
    const q = await queuedVia("Earlier Co", "ranked")
    expect((await row(q.id)).override_created_at).toBeNull()
    await setStatus(q.postingId, "skipped", "weak_core_match")
    const again = createApplicationResponseSchema.parse((await expectStatus(create(q.postingId), 200)).body)
    expect(again).toMatchObject({ created: false, application: { id: q.id, override: { status: "skipped", skipReason: "weak_core_match", applies: true } } })
    expect(await row(q.id)).toMatchObject({ override_status: "skipped", override_skip_reason: "weak_core_match", submission_state: "queued", state: "documents_ready" })
    expect(await service().submit(q.id, "automatic")).toEqual({ result: "confirmed" })
  })
})

describe("a queued override when its posting's status or visibility changes", () => {
  it.each(["skipped", "excluded"] as const)("a %s override whose posting becomes hidden is dropped as posting_closed with no page opened", async (status) => {
    await passGate()
    const q = await queuedVia(`Hide ${status}`, status)
    await hide(q.postingId)
    expect(await service().submit(q.id, "automatic")).toEqual({ result: "refused", refusal: "posting_closed" })
    expect(forms.opened).toBe(0)
    // r-AA (AA-2.5, D8, apply-anyway.feature:364): back to documents ready, with drop detail hidden.
    expect(await row(q.id)).toMatchObject({ submission_state: null, state: "documents_ready" })
    const events = await database.db.selectFrom("submission_event").select(["kind", "detail"]).where("application_id", "=", q.id).execute()
    expect(events).toEqual([{ kind: "queued_posting_dropped", detail: "hidden" }])
  })

  it("an excluded override whose posting becomes evaluation_failed is dropped", async () => {
    await passGate()
    const q = await queuedVia("Excl Failed Co", "excluded")
    await setStatus(q.postingId, "evaluation_failed")
    expect(await service().submit(q.id, "automatic")).toEqual({ result: "refused", refusal: "posting_closed" })
    expect(forms.opened).toBe(0)
  })

  it("an override whose posting moves skipped -> ranked is submitted and keeps its override mark", async () => {
    await passGate()
    const q = await queuedVia("Up Co", "skipped")
    await setStatus(q.postingId, "ranked")
    expect(await service().submit(q.id, "automatic")).toEqual({ result: "confirmed" })
    // v1.24.0: the stored decision stays; the posting became ranked so it is submitted as ranked (AA-2.3).
    expect((await row(q.id)).override_created_at).not.toBeNull()
  })

  // r-AA (AA-2.3, D3, apply-anyway.feature:376) supersedes "still submitted": the check compares at check time, not a latch.
  it("an override whose posting moves skipped -> ranked -> excluded is dropped as override_mismatch", async () => {
    await passGate()
    const q = await queuedVia("Flip Co", "skipped")
    await setStatus(q.postingId, "ranked")
    await setStatus(q.postingId, "excluded", "violated_rule")
    expect(await service().submit(q.id, "automatic")).toEqual({ result: "refused", refusal: "posting_closed" })
    expect(forms.clicks).toEqual([])
    const events = await database.db.selectFrom("submission_event").select(["kind", "detail"]).where("application_id", "=", q.id).execute()
    expect(events).toEqual([{ kind: "queued_posting_dropped", detail: "override_mismatch" }])
  })

  it("an override whose posting is mid re-check (checking) is dropped (contract names only evaluation_failed and hidden)", async () => {
    await passGate()
    const q = await queuedVia("Recheck Co", "skipped")
    await setStatus(q.postingId, "checking")
    expect(await service().submit(q.id, "automatic")).toEqual({ result: "refused", refusal: "posting_closed" })
  })

  it("a non-override created on ranked whose posting is later skipped is still dropped (unchanged behaviour)", async () => {
    await passGate()
    const q = await queuedVia("Plain Co", "ranked")
    await setStatus(q.postingId, "skipped", "weak_core_match")
    expect(await service().submit(q.id, "automatic")).toEqual({ result: "refused", refusal: "posting_closed" })
  })
})

describe("every submission rule still applies to an override", () => {
  it("the daily cap: a 6th automatic submission that is an override is refused and carried to tomorrow, no page opened", async () => {
    await passGate()
    for (let i = 0; i < 5; i += 1) expect(await service().submit((await queuedVia(`Cap ${i}`, "ranked")).id, "automatic")).toEqual({ result: "confirmed" })
    const q = await queuedVia("Cap Override", "skipped")
    const opened = forms.opened
    expect(await service().submit(q.id, "automatic")).toEqual({ result: "refused", refusal: "cap_reached" })
    expect(forms.opened).toBe(opened)
    expect(await row(q.id)).toMatchObject({ submission_state: "queued" })
    expect(submissionStatusSchema.parse((await candidate.get("/v1/submission/status").expect(200)).body)).toMatchObject({ todayCount: 5, queuedForTomorrow: 1 })
  })

  it("an override counts toward the cap once confirmed", async () => {
    await passGate()
    expect(await service().submit((await queuedVia("Counted", "excluded")).id, "automatic")).toEqual({ result: "confirmed" })
    expect(submissionStatusSchema.parse((await candidate.get("/v1/submission/status").expect(200)).body).todayCount).toBe(1)
  })

  it("global pause: an override starts nothing", async () => {
    await passGate()
    const q = await queuedVia("Paused Co", "skipped")
    await database.db.updateTable("control_state").set({ global_paused: true }).execute()
    expect(await service().submit(q.id, "automatic")).toEqual({ result: "refused", refusal: "paused" })
    expect(forms.opened).toBe(0)
    expect((await row(q.id)).submission_state).toBe("queued")
  })

  it("cost pause: an override starts nothing", async () => {
    await passGate()
    const q = await queuedVia("Cost Co", "excluded")
    await database.db.updateTable("control_state").set({ cost_paused: true }).execute()
    expect(await service().submit(q.id, "automatic")).toEqual({ result: "refused", refusal: "paused" })
    expect(forms.opened).toBe(0)
  })

  it("Activation Gate not passed: an override is refused and logged, no page", async () => {
    const q = await queuedVia("Gate Co", "skipped")
    expect(await service().submit(q.id, "automatic")).toEqual({ result: "refused", refusal: "gate_not_passed" })
    expect(forms.opened).toBe(0)
  })

  it("automatic submission off: the daily run submits no override", async () => {
    await passGate()
    await database.db.updateTable("activation_state").set({ automatic_enabled: false }).execute()
    await queuedVia("Off Co", "skipped")
    expect(await service().runDaily()).toEqual({ submitted: 0, carriedOver: 0, stoppedBy: "automatic_disabled" })
    expect(forms.opened).toBe(0)
  })

  it("an existing application on the same requisition refuses an override as duplicate; nothing clicked", async () => {
    await passGate()
    const q = await queuedVia("Dup Co", "excluded")
    await candidate.post("/v1/existing-applications").send({ company: "Dup Co", roleTitle: "Frontend Lead", applicationUrl: q.url, requisitionId: q.requisition, appliedOn: "2026-09-30" }).expect(201)
    expect(await service().submit(q.id, "automatic")).toEqual({ result: "refused", refusal: "duplicate" })
    expect(forms.clicks).toEqual([])
  })

  it("an override at a company with an active Application is held for same-company review", async () => {
    await passGate()
    expect(await service().submit((await queuedVia("Same Co", "ranked")).id, "automatic")).toEqual({ result: "confirmed" })
    const q = await queuedVia("same co", "skipped")
    expect(await service().submit(q.id, "automatic")).toEqual({ result: "blocked" })
    expect(await row(q.id)).toMatchObject({ blocked_reason: "same_company_review" })
    expect(forms.clicks).toHaveLength(1)
  })

  it("the daily run picks up overrides with ranked ones (no Match evidence needed) and stops at the cap", async () => {
    await passGate()
    const overrides = [await queuedVia("Run Skip", "skipped"), await queuedVia("Run Excl", "excluded")]
    for (let i = 0; i < 4; i += 1) await queuedVia(`Run ${i}`, "ranked")
    expect(await service().runDaily()).toEqual({ submitted: 5, carriedOver: 1, stoppedBy: "cap_reached" })
    const states = await Promise.all(overrides.map(async (o) => (await row(o.id)).submission_state))
    expect(states.every((s) => s === "confirmed" || s === "queued")).toBe(true)
  })
})

describe("migration 0025-apply-anyway on existing rows", () => {
  it("down then up: an existing Application survives with candidate_override_at null, the column is nullable timestamptz with no default, the marker is recorded", async () => {
    const p = await posting("Legacy Co", "ranked")
    const created = createApplicationResponseSchema.parse((await expectStatus(create(p.id), 201)).body)
    // Drive the module directly (not the Migrator), so kysely_migration is untouched.
    await applyAnyway.down(database.db as never)
    const columnsAfterDown = await sql<{ n: number }>`select count(*)::int as n from information_schema.columns where table_name = 'application' and column_name = 'candidate_override_at'`.execute(database.db)
    expect(columnsAfterDown.rows[0]!.n).toBe(0)
    expect(await database.db.selectFrom("application").select("id").where("id", "=", created.application.id).execute()).toHaveLength(1)
    await applyAnyway.up(database.db as never)
    const column = await sql<{ is_nullable: string; data_type: string; column_default: string | null }>`
      select is_nullable, data_type, column_default from information_schema.columns where table_name = 'application' and column_name = 'candidate_override_at'`.execute(database.db)
    expect(column.rows).toEqual([{ is_nullable: "YES", data_type: "timestamp with time zone", column_default: null }])
    expect((await row(created.application.id)).candidate_override_at).toBeNull()
    const marker = await sql<{ n: number }>`select count(*)::int as n from migration_marker where name = '0025-apply-anyway'`.execute(database.db)
    expect(marker.rows[0]!.n).toBe(1)
    // The runtime role (the api's own connection) can still write an override after the re-add.
    const q = await posting("After Up Co", "excluded")
    expect((await create(q.id)).status).toBe(201)
  })
})
