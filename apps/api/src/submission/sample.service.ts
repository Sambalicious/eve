import { Inject, Injectable } from "@nestjs/common"
import {
  type FormAnswersResponse,
  type PrepareSamplesResult,
  REQUIRED_SAMPLES,
  type RuleNameValue,
  type SampleStateValue,
  type SamplesResponse,
  type SubmissionSummary,
} from "@eve/contracts"

import { summaryOf } from "../documents/documents.service.js"
import type { StoredRule } from "../db/schema.js"
import { type RoleFamily, rankPostings } from "../discovery/rules/ranking.js"
import { ApiException } from "../http/api-exception.js"
import { CLOCK, type Clock } from "../shared/clock.js"
import { previewAnswers } from "./answer-preview.js"
import { SampleRepository } from "./sample.repository.js"
import { submissionOf } from "./submission-state.service.js"
import { SubmissionRepository } from "./submission.repository.js"

/**
 * Activation Gate samples (AC 2.1, FE5-B1). Before the gate passes, the best-
 * ranked eligible strong-Match Applications with ready documents become
 * samples awaiting review, only as many as the five still need. One company
 * gets at most one sample, and recorded existing applications are skipped.
 */
@Injectable()
export class SampleService {
  constructor(
    private readonly samples: SampleRepository,
    private readonly submissions: SubmissionRepository,
    @Inject(CLOCK) private readonly clock: Clock
  ) {}

  /** Under the activation row lock, so two runs (api action and the worker's daily job) add the needed samples once. */
  prepare(): Promise<PrepareSamplesResult> {
    return this.samples.transaction(async (trx) => {
      const activation = await this.samples.lockActivation(trx)
      if (activation.gate_passed_at !== null) return { created: 0, stoppedBy: "gate_passed" as const }
      const control = await this.samples.readControl(trx)
      if (control.global_paused || control.cost_paused) return { created: 0, stoppedBy: "paused" as const }
      if (!(await this.samples.hasApprovedProfile(trx))) return { created: 0, stoppedBy: "career_profile_not_approved" as const }
      const needed = REQUIRED_SAMPLES - (await this.samples.openSamples(trx))
      if (needed <= 0) return { created: 0, stoppedBy: null }
      const rows = await this.samples.candidates(trx)
      const byId = new Map(rows.map((row) => [row.id, row]))
      // Slice 8d (RF-28): ranked by posting id, as the Ranked tab breaks a full tie, then mapped back to Applications.
      const applicationOf = new Map(rows.map((row) => [row.job_posting_id, row.id]))
      const order = rankPostings(
        rows.map((row) => ({
          id: row.job_posting_id,
          family: (row.role_family ?? "other") as RoleFamily,
          coverage: row.total_count ? row.covered_count / row.total_count : 0,
          discoveredAt: row.discovered_at,
          fromEmployerBoard: row.origin === "employer_board",
        }))
      ).map((postingId) => applicationOf.get(postingId) as string)
      const companies = new Set<string>()
      const picked: string[] = []
      for (const id of order) {
        if (picked.length === needed) break
        const company = (byId.get(id)?.company ?? "").trim().toLowerCase()
        if (company !== "" && companies.has(company)) continue
        if (company !== "") companies.add(company)
        picked.push(id)
      }
      await this.samples.markAwaiting(trx, picked, this.clock.now())
      return { created: picked.length, stoppedBy: picked.length < needed ? ("no_candidates" as const) : null }
    })
  }

  awaitingWithoutFormRead(): Promise<string[]> {
    return this.samples.awaitingWithoutFormRead()
  }

  async list(state: SampleStateValue): Promise<SamplesResponse> {
    const rows = await this.samples.listByState(state)
    return {
      rows: rows.map((row) => ({
        application: summaryOf(row),
        submission: submissionOf(row),
        applicationSystem: row.application_system,
        match: row.covered_count === null || row.total_count === null ? null : { coveredCount: row.covered_count, totalCount: row.total_count },
        unverifiedLabels: unverified(row.rules),
      })),
    }
  }

  async summary(): Promise<SubmissionSummary> {
    const counts = await this.samples.summary()
    return {
      samples: { awaitingReview: Number(counts.awaiting), approved: Number(counts.approved), rejected: Number(counts.rejected) },
      blocked: Number(counts.blocked),
      held: Number(counts.held),
      uncertain: Number(counts.uncertain),
    }
  }

  /** The planned answers for the form as last read by the worker, from the Candidate's current answers and settings. */
  async formAnswers(applicationId: string): Promise<FormAnswersResponse> {
    if (!(await this.samples.applicationExists(applicationId))) throw new ApiException("not_found")
    const read = await this.samples.findFormRead(applicationId)
    if (!read) return { available: false, readAt: null, answers: [] }
    const sources = await this.submissions.loadAnswerSources()
    return { available: true, readAt: read.read_at.toISOString(), answers: previewAnswers(read.controls, sources) }
  }
}

function unverified(rules: readonly StoredRule[] | null): RuleNameValue[] {
  return (rules ?? []).filter((rule) => rule.result === "unverified").map((rule) => rule.rule as RuleNameValue)
}
