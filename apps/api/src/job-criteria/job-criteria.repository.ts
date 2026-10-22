import { Injectable } from "@nestjs/common"
import type { JobCriteriaRequest } from "@eve/contracts"
import { sql } from "kysely"

import { TenantDatabase } from "../db/tenant-database.js"
import { type StoredJobCriteria, criteriaOf, criteriaRow } from "../discovery/discovery.repository.js"
import { canonicalEntries, decisionCriteria } from "../discovery/rules/job-criteria.js"
import { type ChangedDecision, type StoredDecision, redecide } from "./redecide.js"

export type SaveResult = Readonly<{
  criteria: StoredJobCriteria
  considered: number
  changed: readonly ChangedDecision[]
}>

/** Architecture "Save and re-decision": bounds a save waiting on an evaluation, and a stuck save. */
const SAVE_LOCK_TIMEOUT = "3s"
const SAVE_STATEMENT_TIMEOUT = "10s"

type DecisionRow = {
  id: string
  status: string
  skip_reason: string | null
  verdict: string
  covered_count: number
  total_count: number
  /** String names only (SEC-008): entries that are not objects with a string name are left out in SQL. */
  names: string[] | null
}

/**
 * EPIC-0002 A1: every statement runs in the scope's `CandidateTx`; the
 * Candidate's `job_criteria` row and `match_evidence` name `candidate_id`.
 * The re-decision reads and writes the Candidate's own `candidate_posting`
 * rows (item 6), so one Candidate's save never changes another's status.
 */
@Injectable()
export class JobCriteriaRepository {
  constructor(private readonly tenant: TenantDatabase) {}

  async read(): Promise<StoredJobCriteria> {
    return criteriaOf(await this.tenant.run((tx, candidateId) => criteriaRow(tx, candidateId).executeTakeFirstOrThrow()))
  }

  /**
   * One transaction (AC 5.5): lock the criteria row FOR UPDATE, store the new
   * values with version + 1, re-decide every ranked or skipped posting with
   * Match evidence from stored counts and names (malformed entries ignored,
   * SEC-008), write only the changed rows,
   * then stamp threshold, criteria version and canonical entries on every
   * ranked or skipped posting's evidence. Any failure rolls all of it back.
   * Never touches an Application, AI call or spend row (AC 5.3, 5.8).
   */
  async saveAndRedecide(request: JobCriteriaRequest): Promise<SaveResult> {
    return this.tenant.run(async (trx, candidateId) => {
      await sql`set local lock_timeout = ${sql.lit(SAVE_LOCK_TIMEOUT)}`.execute(trx)
      await sql`set local statement_timeout = ${sql.lit(SAVE_STATEMENT_TIMEOUT)}`.execute(trx)
      await trx.selectFrom("job_criteria").select("version").where("candidate_id", "=", candidateId).forUpdate().executeTakeFirstOrThrow()
      const updated = await trx
        .updateTable("job_criteria")
        .set({
          min_core_match_percent: request.minCoreMatchPercent,
          frameworks: request.frameworks,
          technologies: request.technologies,
          version: sql<number>`version + 1`,
          updated_at: sql<Date>`now()`,
        })
        .where("candidate_id", "=", candidateId)
        .returningAll()
        .executeTakeFirstOrThrow()
      const criteria = criteriaOf(updated)
      const entries = canonicalEntries(criteria.frameworks, criteria.technologies)

      const { rows } = await sql<DecisionRow>`
        select p.id, cp.status, cp.skip_reason, m.verdict, m.covered_count, m.total_count,
               case when p.technologies is null then null
                    else array(select e ->> 'name' from jsonb_array_elements(p.technologies) as e
                               where jsonb_typeof(e) = 'object' and jsonb_typeof(e -> 'name') = 'string') end as names
        from candidate_posting cp
        join job_posting p on p.id = cp.job_posting_id
        join match_evidence m on m.job_posting_id = cp.job_posting_id and m.candidate_id = cp.candidate_id
        where cp.candidate_id = ${candidateId}::uuid and cp.status in ('ranked', 'skipped')`.execute(trx)
      const { considered, changed } = redecide(rows.map(toStoredDecision), decisionCriteria(criteria))

      if (changed.length > 0) {
        const ids = changed.map((row) => row.id)
        await sql`
          update candidate_posting cp
          set status = c.status, skip_reason = c.reason, skip_detail = null
          from unnest(${ids}::uuid[], ${changed.map((row) => row.status)}::text[], ${changed.map((row) => row.skipReason)}::text[]) as c(id, status, reason)
          where cp.candidate_id = ${candidateId}::uuid and cp.job_posting_id = c.id`.execute(trx)
        await sql`
          update match_evidence m
          set verdict = c.verdict, weak_reason = c.weak_reason
          from unnest(${ids}::uuid[], ${changed.map((row) => row.verdict)}::text[], ${changed.map((row) => row.weakReason)}::text[]) as c(id, verdict, weak_reason)
          where m.candidate_id = ${candidateId}::uuid and m.job_posting_id = c.id`.execute(trx)
      }
      await sql`
        update match_evidence
        set threshold = ${criteria.minCoreMatchPercent}::numeric / 100,
            criteria_version = ${criteria.version},
            criteria_technologies = ${entries}::text[]
        where candidate_id = ${candidateId}::uuid
          and job_posting_id in (select job_posting_id from candidate_posting where candidate_id = ${candidateId}::uuid and status in ('ranked', 'skipped'))`.execute(trx)
      return { criteria, considered, changed }
    })
  }
}

function toStoredDecision(row: DecisionRow): StoredDecision {
  return {
    id: row.id,
    status: row.status,
    skipReason: row.skip_reason,
    verdict: row.verdict,
    coveredCount: row.covered_count,
    totalCount: row.total_count,
    technologyNames: row.names,
  }
}
