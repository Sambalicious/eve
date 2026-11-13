import { randomUUID } from "node:crypto"

import type { INestApplication } from "@nestjs/common"
import { type ExtensionFillRequest, extensionFillResponseSchema } from "@eve/contracts"
import { afterAll, beforeAll, beforeEach, describe, expect, it } from "vitest"

import { Browser } from "./support/browser.js"
import { insertEligibilityFor, insertPostingFor } from "./support/candidate-posting.js"
import { FakeGoogle } from "./support/fake-google.js"
import { type TestDatabase, startMigratedDatabase } from "./support/postgres.js"
import { insertSecondCandidate } from "./support/second-candidate.js"
import { type SignedInCandidate, signInCandidate } from "./support/signed-in.js"
import { TEST_CLIENT_ID, TEST_CLIENT_SECRET, createTestApp } from "./support/test-app.js"
import { TestClock } from "./support/test-clock.js"

/**
 * ADR 0016 slice 1: `POST /v1/extension/fill` against real Postgres and the
 * real api app. The extension's page reader is simulated by the request body;
 * nothing reaches a network host, and the endpoint writes nothing.
 */
let database: TestDatabase
let google: FakeGoogle
let app: INestApplication
let browser: Browser
let candidate: SignedInCandidate
const clock = new TestClock("2026-10-20T09:00:00.000Z")
const APPLY_HOST = "boards.greenhouse.io"
const FILL = "/v1/extension/fill"

beforeAll(async () => {
  database = await startMigratedDatabase()
  google = await FakeGoogle.create(TEST_CLIENT_ID, TEST_CLIENT_SECRET)
  google.listen()
  app = await createTestApp({ databaseUrl: database.url, clock })
  browser = new Browser(app, google)
  candidate = await signInCandidate(browser)
})

beforeEach(async () => {
  clock.set("2026-10-20T09:00:00.000Z")
  for (const table of ["application", "candidate_posting", "job_posting", "eligibility_result", "approved_answer", "submission_event"] as const) {
    await database.db.deleteFrom(table).execute()
  }
  await database.db.updateTable("candidate_contact").set({ full_name: "Ada Okafor", lines: JSON.stringify(["Lagos, Nigeria", "ada@example.com", "+234 800 000 0000"]) }).execute()
})

afterAll(async () => {
  await app?.close()
  google?.close()
  await database?.stop()
})

/** A documents-ready Application whose stored URL is the employer's form. */
async function readyApplication(owner: string, options: { company?: string; url?: string } = {}) {
  const postingId = randomUUID()
  const requisition = `R-${randomUUID().slice(0, 6)}`
  const company = options.company ?? "Acme Payments"
  const url = options.url ?? `https://${APPLY_HOST}/${company.toLowerCase().replace(/\W+/g, "")}/jobs/${requisition}`
  await insertPostingFor(database.db, owner, {
    id: postingId,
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
    status: "ranked",
    skip_reason: null,
    skip_detail: null,
    evaluation_failure: null,
    role_family: "senior_frontend",
    discovered_at: new Date("2026-10-19T09:00:00.000Z"),
    evaluated_at: new Date("2026-10-19T09:00:00.000Z"),
  })
  await insertEligibilityFor(database.db, owner, postingId)
  const id = randomUUID()
  await database.db
    .insertInto("application")
    .values({
      candidate_id: owner,
      id,
      job_posting_id: postingId,
      application_url: url,
      requisition_id: requisition,
      company,
      role_title: "Senior Frontend Engineer",
      state: "documents_ready",
      career_profile_version: 1,
      blocked_document: null,
      blocked_claim: null,
      failure: null,
      created_at: new Date("2026-10-19T09:00:00.000Z"),
      updated_at: new Date("2026-10-19T09:00:00.000Z"),
    })
    .execute()
  return { id, url, company }
}

const row = (id: string) => database.db.selectFrom("application").selectAll().where("id", "=", id).executeTakeFirstOrThrow()

/** The contact fields the answer rules fill from settings alone. */
const CONTACT_FIELDS: ExtensionFillRequest["fields"] = [
  { ref: "f0", label: "First name", kind: "text", required: true },
  { ref: "f1", label: "Email", kind: "text", required: true },
  { ref: "f2", label: "Location", kind: "text", required: true },
  // A document answer is planned but not returned in slice 1.
  { ref: "f3", label: "Resume", kind: "file", required: true },
]

const fill = (body: ExtensionFillRequest) => candidate.post(FILL).send(body)

describe("POST /v1/extension/fill: the Candidate's own Application", () => {
  it("returns the planned values for an owned ready Application, and no document answer", async () => {
    const application = await readyApplication(database.operatorId)
    const response = await fill({ url: application.url, fields: CONTACT_FIELDS }).expect(200)
    const body = extensionFillResponseSchema.parse(response.body)
    expect(body.application).toEqual({ id: application.id, company: "Acme Payments", roleTitle: "Senior Frontend Engineer" })
    expect(body.values).toEqual([
      { ref: "f0", value: "Ada", kind: "text" },
      { ref: "f1", value: "ada@example.com", kind: "text" },
      { ref: "f2", value: "Lagos, Nigeria", kind: "text" },
    ])
    expect(body.unanswered).toEqual([])
    expect(response.headers["cache-control"]).toBe("no-store")
  })

  it("matches host and path when the page adds a trailing slash, a query and a fragment", async () => {
    const application = await readyApplication(database.operatorId)
    const page = `${application.url}/?utm_source=linkedin#apply`
    const body = extensionFillResponseSchema.parse((await fill({ url: page, fields: CONTACT_FIELDS }).expect(200)).body)
    expect(body.application?.id).toBe(application.id)
    expect(body.values).toHaveLength(3)
  })

  it("answers application null for a page no owned Application has", async () => {
    await readyApplication(database.operatorId)
    const body = extensionFillResponseSchema.parse((await fill({ url: `https://${APPLY_HOST}/someone-else/jobs/xyz`, fields: CONTACT_FIELDS }).expect(200)).body)
    expect(body).toEqual({ application: null, values: [], unanswered: [] })
  })

  it("never matches another Candidate's Application URL", async () => {
    const otherId = await insertSecondCandidate(database.db)
    const foreign = await readyApplication(otherId, { company: "Other Co" })
    const body = extensionFillResponseSchema.parse((await fill({ url: foreign.url, fields: CONTACT_FIELDS }).expect(200)).body)
    expect(body).toEqual({ application: null, values: [], unanswered: [] })
  })

  it("still answers the plan for an Application that no longer applies, and changes nothing", async () => {
    const application = await readyApplication(database.operatorId)
    for (const state of ["manual", "declined", "not_submitted"] as const) {
      await database.db.updateTable("application").set({ submission_state: state }).where("id", "=", application.id).execute()
      const before = await row(application.id)
      const body = extensionFillResponseSchema.parse((await fill({ url: application.url, fields: CONTACT_FIELDS }).expect(200)).body)
      expect(body.application).toEqual({ id: application.id, company: "Acme Payments", roleTitle: "Senior Frontend Engineer" })
      expect(body.values).toHaveLength(3)
      expect(await row(application.id)).toEqual(before)
    }
  })

  it("returns the partial values and the required question it cannot answer, without guessing", async () => {
    const application = await readyApplication(database.operatorId)
    const fields: ExtensionFillRequest["fields"] = [
      { ref: "f0", label: "First name", kind: "text", required: true },
      { ref: "f1", label: "What is your favourite colour?", kind: "text", required: true },
    ]
    const body = extensionFillResponseSchema.parse((await fill({ url: application.url, fields }).expect(200)).body)
    expect(body.values).toEqual([{ ref: "f0", value: "Ada", kind: "text" }])
    expect(body.unanswered).toEqual([{ ref: "f1", label: "What is your favourite colour?" }])
  })

  it("lists the field that hard-blocks the plan (a declaration) and stops there", async () => {
    const application = await readyApplication(database.operatorId)
    const fields: ExtensionFillRequest["fields"] = [
      { ref: "f0", label: "First name", kind: "text", required: true },
      { ref: "f1", label: "I certify that the information above is true", kind: "checkbox", required: true },
      { ref: "f2", label: "Email", kind: "text", required: true },
    ]
    const body = extensionFillResponseSchema.parse((await fill({ url: application.url, fields }).expect(200)).body)
    expect(body.values).toEqual([{ ref: "f0", value: "Ada", kind: "text" }])
    expect(body.unanswered).toEqual([{ ref: "f1", label: "I certify that the information above is true" }])
  })

  it("writes nothing: the Application row, its state and its updated_at are byte-equal after the call", async () => {
    const application = await readyApplication(database.operatorId)
    const before = await row(application.id)
    await fill({ url: application.url, fields: CONTACT_FIELDS }).expect(200)
    expect(await row(application.id)).toEqual(before)
    expect(await database.db.selectFrom("submission_event").selectAll().where("application_id", "=", application.id).execute()).toEqual([])
  })

  it("refuses 201 fields with 400 bad_request", async () => {
    const application = await readyApplication(database.operatorId)
    const fields = Array.from({ length: 201 }, (_value, index): ExtensionFillRequest["fields"][number] => ({ ref: `f${index}`, label: `Question ${index}`, kind: "text", required: false }))
    const response = await fill({ url: application.url, fields }).expect(400)
    expect(response.body.error.code).toBe("bad_request")
  })

  it("refuses a request with no CSRF token with 403 csrf_invalid", async () => {
    const application = await readyApplication(database.operatorId)
    const response = await browser
      .http()
      .post(FILL)
      .set("cookie", candidate.cookie)
      .send({ url: application.url, fields: CONTACT_FIELDS })
      .expect(403)
    expect(response.body.error.code).toBe("csrf_invalid")
  })
})
