import { Logger } from "@nestjs/common"
import { describe, expect, it, vi } from "vitest"

import { CandidateScope } from "../db/candidate-scope.js"
import type { TenantDatabase } from "../db/tenant-database.js"
import { CandidateJobRunner } from "./candidate-job-runner.js"
import { candidateQueue } from "./job-queue.js"
import type { JobQueue } from "./job-queue.js"

const OPERATOR = "00000000-0000-4000-8000-0000000000a1"
const INVITEE = "00000000-0000-4000-8000-0000000000b2"
const REVOKED = "00000000-0000-4000-8000-0000000000c3"
const IDENTITIES: Record<string, { role: "operator" | "candidate"; state: "active" | "revoked" | "deleting" }> = {
  [OPERATOR]: { role: "operator", state: "active" },
  [INVITEE]: { role: "candidate", state: "active" },
  [REVOKED]: { role: "candidate", state: "revoked" },
}
const tenant = {
  operatorId: async () => OPERATOR,
  candidateIdentity: async (id: string) => IDENTITIES[id],
} as unknown as TenantDatabase
const runner = new CandidateJobRunner({} as JobQueue, tenant)

const STRICT = candidateQueue<{ postingId: string }>("test.strict")
const LEGACY = candidateQueue<{ applicationId: string }>("test.legacy", { legacyMissingIsOperator: true })
const SUBMISSION = candidateQueue<{ applicationId: string }>("test.submission", { legacyMissingIsOperator: true, operatorOnlyUntil: "submission" })

function recording() {
  const calls: { candidateId: string; scope: string | undefined; data: unknown }[] = []
  return { calls, handler: async (candidateId: string, data: unknown) => void calls.push({ candidateId, scope: CandidateScope.current(), data }) }
}

describe("CandidateJobRunner (data-isolation.feature:361, :391, :612)", () => {
  it("runs the handler in the job's Candidate scope with the payload minus the ID", async () => {
    const { calls, handler } = recording()
    expect(await runner.run(STRICT, { candidateId: INVITEE, postingId: "p1" }, handler)).toEqual({ result: "ran", candidateId: INVITEE })
    expect(calls).toEqual([{ candidateId: INVITEE, scope: INVITEE, data: { postingId: "p1" } }])
  })

  it("refuses a job with no Candidate ID, logs the refusal and runs nothing (:391)", async () => {
    const { calls, handler } = recording()
    const warn = vi.spyOn(Logger.prototype, "warn").mockImplementation(() => undefined)
    try {
      expect(await runner.run(STRICT, { postingId: "p1" }, handler)).toEqual({ result: "refused", reason: "missing_candidate_id" })
      expect(await runner.run(STRICT, { candidateId: "nope", postingId: "p1" }, handler)).toEqual({ result: "refused", reason: "missing_candidate_id" })
      expect(warn.mock.calls.map((call) => String(call[0]))).toContain("Refused a test.strict job: missing_candidate_id")
    } finally {
      warn.mockRestore()
    }
    expect(calls).toEqual([])
  })

  it("treats a missing ID as the Operator on a queue with pre-migration payloads (submission.sample before 0010)", async () => {
    const { calls, handler } = recording()
    expect(await runner.run(LEGACY, { applicationId: "a1" }, handler)).toEqual({ result: "ran", candidateId: OPERATOR })
    expect(calls[0]?.scope).toBe(OPERATOR)
  })

  it("refuses an unknown or revoked Candidate", async () => {
    const { calls, handler } = recording()
    expect(await runner.run(STRICT, { candidateId: "00000000-0000-4000-8000-0000000000ff", postingId: "p" }, handler)).toEqual({ result: "refused", reason: "candidate_not_active" })
    expect(await runner.run(STRICT, { candidateId: REVOKED, postingId: "p" }, handler)).toEqual({ result: "refused", reason: "candidate_not_active" })
    expect(calls).toEqual([])
  })

  it("before conversion, refuses a non-Operator on an Operator-only queue and runs the Operator's job (:612)", async () => {
    const { calls, handler } = recording()
    expect(await runner.run(SUBMISSION, { candidateId: INVITEE, applicationId: "a1" }, handler)).toEqual({ result: "refused", reason: "feature_not_yet_available" })
    expect(await runner.run(SUBMISSION, { candidateId: OPERATOR, applicationId: "a2" }, handler)).toEqual({ result: "ran", candidateId: OPERATOR })
    expect(calls.map((call) => call.data)).toEqual([{ applicationId: "a2" }])
  })
})
