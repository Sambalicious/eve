import type { INestApplication } from "@nestjs/common"
import { jobPostingDetailSchema, pasteJobLinkResponseSchema } from "@eve/contracts"
import { HttpResponse, http } from "msw"
import { afterAll, beforeAll, beforeEach, describe, expect, it } from "vitest"

import { SESSION_COOKIE } from "../src/auth/cookies.js"
import { DiscoveryService } from "../src/discovery/discovery.service.js"
import { Browser } from "./support/browser.js"
import { FakeAnthropic, OutboundRecorder } from "./support/fake-anthropic.js"
import { FakeGoogle } from "./support/fake-google.js"
import { type TestDatabase, startMigratedDatabase } from "./support/postgres.js"
import { type SignedInCandidate, signInCandidate } from "./support/signed-in.js"
import { TEST_CLIENT_ID, TEST_CLIENT_SECRET, createTestApp } from "./support/test-app.js"
import { TestClock } from "./support/test-clock.js"

/**
 * QA-owned gap test (EPIC-0007 Phase 2 gate, run epic-0007-p2). Phase 2 adds no
 * API change: "Check this job" sends the existing POST /v1/job-postings/links
 * request. These cover the two check-this-job.feature r2 scenarios that no
 * existing api test exercised:
 *
 *   - :158 "The warning is client-side only and the API treats a linkedin.com
 *     URL as today": a direct API paste of a linkedin.com URL is stored as
 *     pasted_link, skipped as unsupported_application_system, with no outbound
 *     request and no AI call.
 *   - :173 "The same URL pasted through both forms gives the same stored
 *     result": two Candidates with identical settings, Career Profiles and stubs
 *     paste the same Greenhouse URL and get equal outcomes.
 *   - outbound-and-separation.feature "Phase 2 spends only what the existing
 *     pasted-link evaluation spends": during the cost pause the paste is saved
 *     and waits, with no ai_call row and no spend entry.
 */
let database: TestDatabase
let google: FakeGoogle
let anthropic: FakeAnthropic
let outbound: OutboundRecorder
let app: INestApplication
let ada: SignedInCandidate
let bola: SignedInCandidate
let bolaId: string
const clock = new TestClock("2026-10-24T09:00:00.000Z")
const BOLA_SUB = "200000000000000000707"
const BOLA_EMAIL = "bola.qa@example.test"

const GREENHOUSE_URL = "https://boards.greenhouse.io/acme/jobs/4012345"
const LINKEDIN_URL = "https://www.linkedin.com/jobs/view/3999999999"
const POSTING_TEXT =
  "Remote, open to candidates in Nigeria. Salary USD 60,000–80,000 per year. Core hours 10:00–18:00 WAT. Acme builds payment APIs for merchants. Build React features. Mentor engineers."

const SECTIONS = [
  {
    id: "s1",
    kind: "experience",
    title: "Senior Frontend Engineer",
    organization: "Brightwave Ltd",
    period: "2021-2024",
    sourceQuote: null,
    facts: [
      { id: "F1", text: "Built a React and TypeScript merchant dashboard from scratch to production", sourceQuote: null },
      { id: "F3", text: "Mentored 6 junior developers", sourceQuote: null },
    ],
  },
]

const STRONG_EXTRACTION = {
  workArrangement: "remote",
  locationQuote: "Remote, open to candidates in Nigeria",
  relocationCountry: null,
  relocationQuote: null,
  sponsorshipQuote: null,
  payQuote: "Salary USD 60,000–80,000 per year",
  hoursQuote: "Core hours 10:00–18:00 WAT",
  employerBusiness: "payment APIs for merchants",
  businessQuote: "Acme builds payment APIs for merchants",
  employmentType: null,
  coreResponsibilities: [
    { text: "Build React features", quote: "Build React features", factId: "F1" },
    { text: "Mentor engineers", quote: "Mentor engineers", factId: "F3" },
  ],
  mandatoryPrerequisites: [],
  niceToHave: [],
}

const greenhousePosting = () =>
  http.get("https://boards-api.greenhouse.io/v1/boards/acme/jobs/4012345", () =>
    HttpResponse.json({ id: 4012345, title: "Senior Frontend Engineer", absolute_url: GREENHOUSE_URL, requisition_id: "4012345", company_name: "Acme", location: { name: "Remote" }, content: POSTING_TEXT })
  )

async function paste(who: SignedInCandidate, url: string) {
  const response = await who.post("/v1/job-postings/links").send({ url })
  await app.get(DiscoveryService).settled()
  return response
}

/** The outcome fields check-this-job.feature :173 compares. Ids and timestamps are per Candidate by design. */
function outcome(detail: ReturnType<typeof jobPostingDetailSchema.parse>) {
  return {
    origin: detail.origin,
    status: detail.status,
    skipReason: detail.skipReason,
    skipDetail: detail.skipDetail,
    evaluationFailure: detail.evaluationFailure,
    roleFamily: detail.roleFamily,
    rank: detail.rank,
    applyMode: detail.applyMode,
    unverifiedLabels: detail.unverifiedLabels,
    technologies: detail.technologies,
    eligibility: detail.eligibility && { arrangement: detail.eligibility.arrangement, rules: detail.eligibility.rules, normalizedMonthlyMaxUsd: detail.eligibility.normalizedMonthlyMaxUsd },
    match: detail.match && { verdict: detail.match.verdict, coveredCount: detail.match.coveredCount, totalCount: detail.match.totalCount, thresholdPercent: detail.match.thresholdPercent, careerProfileVersion: detail.match.careerProfileVersion },
  }
}

beforeAll(async () => {
  database = await startMigratedDatabase()
  google = await FakeGoogle.create(TEST_CLIENT_ID, TEST_CLIENT_SECRET)
  google.listen()
  anthropic = new FakeAnthropic(google.server)
  outbound = new OutboundRecorder(google.server)
  app = await createTestApp({ databaseUrl: database.url, clock })
  ada = await signInCandidate(new Browser(app, google))

  bolaId = (await database.db.insertInto("candidate").values({ email: BOLA_EMAIL, google_sub: BOLA_SUB, role: "candidate", onboarded_at: new Date() } as never).returning("id").executeTakeFirstOrThrow()).id
  await database.db.insertInto("job_criteria").values({ candidate_id: bolaId, min_core_match_percent: 70 }).onConflict((oc) => oc.column("candidate_id").doNothing()).execute()
  const browser = new Browser(app, google)
  const { sessionCookie } = await browser.signIn({ sub: BOLA_SUB, email: BOLA_EMAIL, email_verified: true })
  const csrf = (await browser.getSession(sessionCookie).expect(200)).body.csrfToken as string
  bola = new (ada.constructor as typeof SignedInCandidate)(browser, `${SESSION_COOKIE}=${sessionCookie}`, csrf, BOLA_EMAIL)

  // Identical settings and Career Profiles for both Candidates.
  await ada.post("/v1/ai-provider/approval").send({ termsCheckedOn: "2026-10-16" }).expect(200)
  for (const candidateId of [database.operatorId, bolaId]) {
    await database.db.updateTable("job_criteria").set({ min_core_match_percent: 70, frameworks: [], technologies: [] }).where("candidate_id", "=", candidateId).execute()
    await database.db
      .insertInto("career_profile_version")
      .values({ candidate_id: candidateId, version: 1, status: "approved", source: "edit", resume_upload_id: null, sections: JSON.stringify(SECTIONS), created_at: new Date(), approved_at: new Date() })
      .execute()
  }
})

beforeEach(async () => {
  await app.get(DiscoveryService).settled()
  google.server.resetHandlers()
  anthropic.install()
  anthropic.reset()
  outbound.reset()
  for (const table of ["ai_call", "match_evidence", "eligibility_result", "candidate_posting", "job_posting"] as const) await database.db.deleteFrom(table).execute()
  await database.db.updateTable("control_state").set({ global_paused: false, cost_paused: false }).execute()
})

afterAll(async () => {
  await app?.close()
  google?.close()
  await database?.stop()
})

describe("check-this-job.feature :158 a direct API paste of a linkedin.com URL is handled as today", () => {
  it("stores one pasted_link posting skipped as unsupported_application_system, with no outbound request and no AI call", async () => {
    const response = await paste(ada, LINKEDIN_URL)
    expect(response.status).toBe(201)
    const pasted = pasteJobLinkResponseSchema.parse(response.body)
    expect(pasted).toMatchObject({ created: true, posting: { origin: "pasted_link", status: "skipped", skipReason: "unsupported_application_system", applyMode: "manual" } })
    expect(outbound.urls).toEqual([])
    expect(anthropic.requests).toHaveLength(0)

    const rows = await database.db.selectFrom("candidate_posting").select(["candidate_id", "origin", "status", "skip_reason"]).execute()
    expect(rows).toEqual([{ candidate_id: database.operatorId, origin: "pasted_link", status: "skipped", skip_reason: "unsupported_application_system" }])

    // The same request again is the existing C-LINK-2 answer: 200, created false, same posting, nothing new.
    const again = await paste(ada, LINKEDIN_URL)
    expect(again.status).toBe(200)
    expect(pasteJobLinkResponseSchema.parse(again.body)).toMatchObject({ created: false, posting: { id: pasted.posting.id } })
    expect(await database.db.selectFrom("candidate_posting").select("job_posting_id").execute()).toHaveLength(1)
    expect(outbound.urls).toEqual([])
  })
})

describe("outbound-and-separation.feature: Phase 2 spends only what the existing pasted-link evaluation spends, under the existing ceilings", () => {
  it("during the cost pause a pasted Greenhouse link is saved and waits, with no model call, no ai_call row and no spend entry", async () => {
    await database.db.deleteFrom("spend_entry").execute()
    await database.db.updateTable("control_state").set({ cost_paused: true }).execute()
    google.server.use(greenhousePosting())
    const pasted = pasteJobLinkResponseSchema.parse((await paste(ada, GREENHOUSE_URL)).body)
    expect(pasted).toMatchObject({ created: true, posting: { origin: "pasted_link" } })
    // The POST answers before evaluation; after it settles the posting is saved and waiting (as discovery.int-spec "during the cost pause").
    const detail = jobPostingDetailSchema.parse((await ada.get(`/v1/job-postings/${pasted.posting.id}`).expect(200)).body)
    expect(detail.status).toBe("waiting_to_be_checked")
    expect(anthropic.requests).toHaveLength(0)
    expect(await database.db.selectFrom("ai_call").select("id").execute()).toEqual([])
    expect(await database.db.selectFrom("spend_entry").select("id").execute()).toEqual([])
  })
})

describe("check-this-job.feature :173 the same URL gives the same stored result for Candidates with identical settings", () => {
  it("Ada and Bola paste the same Greenhouse URL and get equal origin, status, Eligibility, Match, Role family, technologies and skip reason", async () => {
    google.server.use(greenhousePosting())
    anthropic.replyWithObject(STRONG_EXTRACTION)
    anthropic.replyWithObject(STRONG_EXTRACTION)

    const first = pasteJobLinkResponseSchema.parse((await paste(ada, GREENHOUSE_URL)).body)
    const second = pasteJobLinkResponseSchema.parse((await paste(bola, GREENHOUSE_URL)).body)
    expect(first.created).toBe(true)
    // Bola has no row of her own yet, so for her the posting is new (tenancy: Ada's row is not revealed).
    expect(second.created).toBe(true)

    const adaDetail = jobPostingDetailSchema.parse((await ada.get(`/v1/job-postings/${first.posting.id}`).expect(200)).body)
    const bolaDetail = jobPostingDetailSchema.parse((await bola.get(`/v1/job-postings/${second.posting.id}`).expect(200)).body)
    expect(adaDetail.status).toBe("ranked")
    expect(outcome(bolaDetail)).toEqual(outcome(adaDetail))

    const holders = await database.db.selectFrom("candidate_posting").select(["candidate_id", "origin"]).orderBy("candidate_id").execute()
    expect(holders.map((row) => row.origin)).toEqual(["pasted_link", "pasted_link"])
    expect(new Set(holders.map((row) => row.candidate_id))).toEqual(new Set([database.operatorId, bolaId]))
    // Only the Greenhouse public API and the model were contacted.
    expect(new Set(outbound.urls.map((url) => new URL(url.split(" ")[1]!).hostname))).toEqual(new Set(["boards-api.greenhouse.io", "api.anthropic.com"]))
  })
})
