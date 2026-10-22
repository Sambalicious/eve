import { Inject, Injectable } from "@nestjs/common"
import type { SampleStateValue } from "@eve/contracts"
import { type Kysely, type Transaction, sql } from "kysely"

import { DATABASE } from "../db/database.module.js"
import type { Database } from "../db/schema.js"
import { applyTransactionTimeouts, transactionTimeouts } from "../db/transaction-timeouts.js"

type Db = Kysely<Database> | Transaction<Database>

/**
 * Bounds a preparation's lock waits (the activation row, then the Job criteria
 * share lock behind a save): 5 s lock, 10 s statement, the create's pair. In the
 * api the pool's 5 s statement_timeout would otherwise end the criteria wait
 * with 57014 instead of 55P03 (QA-G5-2, g6 r1).
 */
export const PREPARE_TIMEOUTS = transactionTimeouts(5_000, 10_000)

/** Queries for Activation Gate samples and the dashboard counts (FE5-B1). Each list is one query. */
@Injectable()
export class SampleRepository {
  constructor(@Inject(DATABASE) private readonly db: Kysely<Database>) {}

  /** A preparation transaction, with PREPARE_TIMEOUTS set before any locking statement. */
  transaction<T>(work: (trx: Transaction<Database>) => Promise<T>): Promise<T> {
    return this.db.transaction().execute(async (trx) => {
      await applyTransactionTimeouts(trx, PREPARE_TIMEOUTS)
      return work(trx)
    })
  }

  /** Serialises preparations: the singleton activation row is the lock (released at commit). */
  lockActivation(trx: Transaction<Database>) {
    return trx.selectFrom("activation_state").selectAll().forUpdate().executeTakeFirstOrThrow()
  }

  /**
   * The Job criteria row FOR SHARE (SEC-002), taken after the activation lock.
   * A save holds it FOR UPDATE while it re-decides postings, so candidates read
   * after this see only committed statuses, and a later save waits for commit.
   */
  async shareCriteria(trx: Transaction<Database>): Promise<void> {
    await trx.selectFrom("job_criteria").select("version").forShare().executeTakeFirstOrThrow()
  }

  readControl(db: Db) {
    return db.selectFrom("control_state").select(["global_paused", "cost_paused"]).executeTakeFirstOrThrow()
  }

  async hasApprovedProfile(db: Db): Promise<boolean> {
    return (await db.selectFrom("career_profile_version").select("version").where("status", "=", "approved").executeTakeFirst()) !== undefined
  }

  /** Samples that count, plus those awaiting review or approved and still in flight (they may count). */
  async openSamples(db: Db): Promise<number> {
    const row = await db
      .selectFrom("application")
      .select((eb) => eb.fn.countAll<string>().as("count"))
      .where((eb) =>
        eb.or([
          eb("sample_counts", "=", true),
          eb("sample_state", "=", "awaiting_review"),
          eb.and([eb("sample_state", "=", "approved"), eb("submission_state", "in", ["submit_claimed", "submitting"])]),
          eb.and([eb("sample_state", "=", "approved"), eb("submission_state", "is", null)]),
        ])
      )
      .executeTakeFirstOrThrow()
    return Number(row.count)
  }

  /**
   * Sample candidates (AC 2.1, design F2): documents ready, not yet in
   * submission or sampling, an automatic posting that is ranked, eligible and a
   * strong Match, not a recorded existing application, and no other active or
   * sampled Application at the same company.
   */
  candidates(db: Db) {
    return db
      .selectFrom("application")
      .innerJoin("job_posting", "job_posting.id", "application.job_posting_id")
      .innerJoin("eligibility_result", "eligibility_result.job_posting_id", "job_posting.id")
      .innerJoin("match_evidence", "match_evidence.job_posting_id", "job_posting.id")
      .select([
        "application.id",
        "application.company",
        "job_posting.id as job_posting_id",
        "job_posting.role_family",
        "job_posting.discovered_at",
        "job_posting.origin",
        "match_evidence.covered_count",
        "match_evidence.total_count",
      ])
      .where("application.state", "=", "documents_ready")
      .where("application.submission_state", "is", null)
      .where("application.sample_state", "is", null)
      .where("job_posting.status", "=", "ranked")
      .where("job_posting.apply_mode", "=", "automatic")
      .where("eligibility_result.eligible", "=", true)
      .where("match_evidence.verdict", "=", "strong")
      .where(({ not, exists, selectFrom }) =>
        not(
          exists(
            selectFrom("existing_application as e")
              .select("e.id")
              .whereRef("e.application_url", "=", "application.application_url")
              .where(sql<boolean>`(e.requisition_id = application.requisition_id or e.requisition_id is null)`)
          )
        )
      )
      .where(({ not, exists, selectFrom }) =>
        not(
          exists(
            selectFrom("application as other")
              .select("other.id")
              .whereRef("other.id", "!=", "application.id")
              .where(sql<boolean>`lower(other.company) = lower(application.company)`)
              .where((eb) =>
                eb.or([
                  eb("other.submission_state", "in", ["queued", "submit_claimed", "submitting", "confirmed", "uncertain", "blocked"]),
                  eb("other.sample_state", "in", ["awaiting_review", "approved"]),
                ])
              )
          )
        )
      )
      .limit(500)
      .execute()
  }

  async markAwaiting(trx: Transaction<Database>, ids: readonly string[], at: Date): Promise<void> {
    if (ids.length === 0) return
    await trx
      .updateTable("application")
      .set({ sample_state: "awaiting_review", updated_at: at })
      .where("id", "in", ids)
      .where("sample_state", "is", null)
      .where("submission_state", "is", null)
      .execute()
  }

  /** Samples in one state with what each row shows (newest change first, at most 500). */
  listByState(state: SampleStateValue) {
    return this.db
      .selectFrom("application")
      .innerJoin("job_posting", "job_posting.id", "application.job_posting_id")
      .leftJoin("match_evidence", "match_evidence.job_posting_id", "job_posting.id")
      .leftJoin("eligibility_result", "eligibility_result.job_posting_id", "job_posting.id")
      .selectAll("application")
      .select((eb) => [
        eb.cast<string | null>("application.submitted_wat_day", "text").as("submitted_wat_day"),
        eb.cast<string | null>("application.queued_for_wat_day", "text").as("queued_for_wat_day"),
        "job_posting.application_system",
        "match_evidence.covered_count",
        "match_evidence.total_count",
        "eligibility_result.rules",
      ])
      .where("application.sample_state", "=", state)
      .orderBy("application.updated_at", "desc")
      .orderBy("application.id")
      .limit(500)
      .execute()
  }

  /** Home's Needs you list and the sidebar badges, in one query. */
  summary() {
    return this.db
      .selectFrom("application")
      .select((eb) => [
        eb.fn.countAll<string>().filterWhere("sample_state", "=", "awaiting_review").as("awaiting"),
        eb.fn.countAll<string>().filterWhere("sample_state", "=", "approved").as("approved"),
        eb.fn.countAll<string>().filterWhere("sample_state", "=", "rejected").as("rejected"),
        eb.fn.countAll<string>().filterWhere((w) => w.and([w("submission_state", "=", "blocked"), w("blocked_reason", "!=", "same_company_review")])).as("blocked"),
        eb.fn.countAll<string>().filterWhere((w) => w.and([w("submission_state", "=", "blocked"), w("blocked_reason", "=", "same_company_review")])).as("held"),
        eb.fn.countAll<string>().filterWhere("submission_state", "=", "uncertain").as("uncertain"),
      ])
      .executeTakeFirstOrThrow()
  }

  findFormRead(applicationId: string) {
    return this.db.selectFrom("application_form_read").selectAll().where("application_id", "=", applicationId).executeTakeFirst()
  }

  /** Samples awaiting review whose form has not been read yet (the worker reads them so the review can list every answer). */
  async awaitingWithoutFormRead(): Promise<string[]> {
    const rows = await this.db
      .selectFrom("application")
      .leftJoin("application_form_read", "application_form_read.application_id", "application.id")
      .select("application.id")
      .where("application.sample_state", "=", "awaiting_review")
      .where("application_form_read.application_id", "is", null)
      .orderBy("application.id")
      .limit(5)
      .execute()
    return rows.map((row) => row.id)
  }

  applicationExists(applicationId: string) {
    return this.db.selectFrom("application").select("id").where("id", "=", applicationId).executeTakeFirst()
  }
}
