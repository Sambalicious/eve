import type { Kysely } from "kysely"

import type { CandidatePostingTable, Database, JobPostingStatus } from "../../src/db/schema.js"

export type CandidatePostingState = Readonly<{
  status: JobPostingStatus
  origin?: CandidatePostingTable["origin"]
  skipReason?: string | null
  skipDetail?: string | null
  evaluationFailure?: string | null
  discoveredAt?: Date
  evaluatedAt?: Date | null
}>

/**
 * EPIC-0002 A1 item 6: a Candidate's state for a shared `job_posting`
 * (`candidate_posting`). Fixtures insert the posting's facts, then call this
 * for every Candidate that holds it. Origin and discovery time default to the
 * posting's own, so a single-Candidate fixture reads as it did before the split.
 * Runs as the bootstrap superuser (the test `db`), which RLS does not bind.
 */
export async function insertCandidatePosting(db: Kysely<Database>, candidateId: string, jobPostingId: string, state: CandidatePostingState): Promise<void> {
  const posting = await db.selectFrom("job_posting").select(["origin", "discovered_at"]).where("id", "=", jobPostingId).executeTakeFirstOrThrow()
  await db
    .insertInto("candidate_posting")
    .values({
      candidate_id: candidateId,
      job_posting_id: jobPostingId,
      origin: state.origin ?? posting.origin,
      status: state.status,
      skip_reason: state.skipReason ?? null,
      skip_detail: state.skipDetail ?? null,
      evaluation_failure: state.evaluationFailure ?? null,
      discovered_at: state.discoveredAt ?? posting.discovered_at,
      evaluated_at: state.evaluatedAt === undefined ? (state.status === "checking" || state.status === "waiting_to_be_checked" ? null : posting.discovered_at) : state.evaluatedAt,
    })
    .execute()
}

/** Sets a Candidate's state for a posting (the test-side replacement for `update job_posting set status = …`). */
export async function setCandidatePosting(db: Kysely<Database>, candidateId: string, jobPostingId: string, patch: Partial<Record<"status" | "skip_reason" | "skip_detail" | "evaluation_failure", string | null>> & { evaluated_at?: Date | null }): Promise<void> {
  await db
    .updateTable("candidate_posting")
    .set(patch as never)
    .where("candidate_id", "=", candidateId)
    .where("job_posting_id", "=", jobPostingId)
    .execute()
}
