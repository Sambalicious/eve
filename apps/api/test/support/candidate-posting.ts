import { type Insertable, type Kysely, sql } from "kysely"

import type { CandidatePostingTable, Database, JobPostingStatus, JobPostingTable } from "../../src/db/schema.js"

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

/** The per-Candidate columns a pre-split fixture wrote on `job_posting`. */
type LegacyState = Readonly<{
  status: JobPostingStatus
  skip_reason?: string | null
  skip_detail?: string | null
  evaluation_failure?: string | null
  evaluated_at?: Date | null
}>

/**
 * Inserts a posting written in the pre-split shape: the shared facts go to
 * `job_posting`, the status, skip and evaluation columns to `candidateId`'s
 * `candidate_posting` row (origin and discovery time copied). Lets the slice 3
 * to 8 fixtures keep their one-object rows (codemod in the item 6 commit).
 */
export async function insertPostingFor(db: Kysely<Database>, candidateId: string, row: Insertable<JobPostingTable> & LegacyState): Promise<void> {
  const { status, skip_reason, skip_detail, evaluation_failure, evaluated_at, ...facts } = row
  await db.insertInto("job_posting").values(facts).execute()
  await db
    .insertInto("candidate_posting")
    .values({
      candidate_id: candidateId,
      job_posting_id: facts.id,
      origin: facts.origin,
      status,
      skip_reason: skip_reason ?? null,
      skip_detail: skip_detail ?? null,
      evaluation_failure: evaluation_failure ?? null,
      discovered_at: facts.discovered_at,
      evaluated_at: evaluated_at ?? null,
    })
    .execute()
}

/**
 * A Candidate's postings as one row source named `job_posting`, with their own
 * state columns: lets a test read `status`, `skip_reason` and the shared facts
 * together, as before the split. The old `job_posting` state columns still
 * exist (unwritten) in the database, so a plain join would be ambiguous.
 */
export function postingsOf(db: Kysely<Database>, candidateId: string) {
  return db.selectFrom((eb) =>
    eb
      .selectFrom("job_posting as p")
      .innerJoin("candidate_posting as cp", "cp.job_posting_id", "p.id")
      .where("cp.candidate_id", "=", candidateId)
      .select([
        "p.id",
        "p.application_url",
        "p.requisition_id",
        "p.title",
        "p.company",
        "p.role_family",
        "p.technologies",
        "p.prefilter_skip",
        "cp.origin",
        "cp.status",
        "cp.skip_reason",
        "cp.skip_detail",
        "cp.evaluation_failure",
        "cp.discovered_at",
        "cp.evaluated_at",
      ])
      .as("job_posting")
  )
}

/** `update candidate_posting` for one Candidate's rows of the postings matching `where` (a shared-fact column). */
export async function setStateWhere(
  db: Kysely<Database>,
  candidateId: string,
  where: Readonly<{ column: "id" | "title" | "company"; value: string }>,
  patch: Partial<Record<"status" | "skip_reason" | "skip_detail" | "evaluation_failure", string | null>> & { evaluated_at?: Date | null }
): Promise<void> {
  await db
    .updateTable("candidate_posting")
    .set(patch as never)
    .where("candidate_id", "=", candidateId)
    .where("job_posting_id", "in", db.selectFrom("job_posting").select("id").where(where.column, "=", where.value))
    .execute()
}

/**
 * For bulk fixtures written with raw SQL in the pre-split shape: gives
 * `candidateId` a `candidate_posting` row, copied from the old `job_posting`
 * state columns, for every posting they do not hold yet. Those columns are
 * still in the database (unwritten by the app) until a later migration drops them.
 */
export async function holdAllPostings(db: Kysely<Database>, candidateId: string): Promise<void> {
  await sql`insert into candidate_posting (candidate_id, job_posting_id, origin, status, skip_reason, skip_detail, evaluation_failure, discovered_at, evaluated_at)
    select ${candidateId}::uuid, p.id, p.origin, p.status, p.skip_reason, p.skip_detail, p.evaluation_failure, p.discovered_at, p.evaluated_at
    from job_posting p where not exists (select 1 from candidate_posting cp where cp.candidate_id = ${candidateId}::uuid and cp.job_posting_id = p.id)`.execute(db)
}
