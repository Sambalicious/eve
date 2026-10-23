import { describe, expect, it, vi } from "vitest"

import { JobQueue, candidateQueue, sharedQueue } from "./job-queue.js"

const SHARED = sharedQueue("test.shared")
const FOR_CANDIDATE = candidateQueue<{ postingId: string }>("test.candidate")
const ID = "00000000-0000-4000-8000-0000000000aa"

function queueWithFakeBoss() {
  const queue = new JobQueue({ databaseUrl: "postgres://unused/unused" })
  const send = vi.spyOn(queue.rawBoss, "send").mockResolvedValue("job-id")
  const work = vi.spyOn(queue.rawBoss, "work").mockResolvedValue("worker-id")
  return { queue, send, work }
}

describe("JobQueue split (architecture r1/r4 Worker job scoping; gap G4)", () => {
  it("sendForCandidate writes the Candidate ID into the payload", async () => {
    const { queue, send } = queueWithFakeBoss()
    await queue.sendForCandidate(FOR_CANDIDATE, ID, { postingId: "p1" }, { singletonKey: "p1" })
    expect(send).toHaveBeenCalledWith("test.candidate", { postingId: "p1", candidateId: ID }, { singletonKey: "p1" })
  })

  it("sendForCandidate refuses an ID that is not a Candidate ID, and a shared queue", async () => {
    const { queue, send } = queueWithFakeBoss()
    await expect(queue.sendForCandidate(FOR_CANDIDATE, "not-a-uuid", { postingId: "p1" })).rejects.toThrow(/Candidate ID/)
    await expect(queue.sendForCandidate(SHARED as never, ID, { postingId: "p1" })).rejects.toThrow(/test\.shared is a shared queue/)
    expect(send).not.toHaveBeenCalled()
  })

  it("sendShared refuses a Candidate queue and a payload carrying a Candidate ID", async () => {
    const { queue, send } = queueWithFakeBoss()
    await expect(queue.sendShared(FOR_CANDIDATE as never, { postingId: "p1" })).rejects.toThrow(/test\.candidate is a Candidate queue/)
    await expect(queue.sendShared(SHARED, { candidateId: ID })).rejects.toThrow(/carries no Candidate ID/)
    expect(send).not.toHaveBeenCalled()
    await queue.sendShared(SHARED, { postingId: "p1" })
    expect(send).toHaveBeenCalledWith("test.shared", { postingId: "p1" }, undefined)
  })

  it("workShared refuses a Candidate queue: Candidate handlers register only through CandidateJobRunner", async () => {
    const { queue, work } = queueWithFakeBoss()
    await expect(queue.workShared(FOR_CANDIDATE as never, {}, async () => undefined)).rejects.toThrow(/CandidateJobRunner/)
    expect(work).not.toHaveBeenCalled()
  })
})
