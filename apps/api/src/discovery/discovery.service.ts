import { Inject, Injectable, Logger } from "@nestjs/common"
import {
  DEFAULT_JOB_CRITERIA,
  normaliseTechnologyName,
  type EligibilitySettings,
  type JobPostingDetail,
  type JobPostingSummary,
  type JobPostingsResponse,
  type JobSourcesResponse,
  type PasteJobLinkResponse,
  type VerifyJobSourceRequest,
} from "@eve/contracts"

import type { JobPostingStatus, JobPostingTable, StoredSection } from "../db/schema.js"
import { ApiException } from "../http/api-exception.js"
import { CLOCK, type Clock } from "../shared/clock.js"
import { checkPastedLink } from "./application-url.js"
import { DiscoveryPipeline } from "./discovery-pipeline.js"
import { DiscoveryRepository } from "./discovery.repository.js"
import { PostingEvaluator, careerFacts } from "./posting-evaluator.js"
import type { StoredJobCriteria } from "./discovery.repository.js"
import { canonicalEntries } from "./rules/job-criteria.js"
import { type RoleFamily, rankPostings } from "./rules/ranking.js"
import { boardUrl } from "./sources/ats-readers.js"

type PostingRow = Readonly<
  Omit<JobPostingTable, "posting_text" | "structured" | "technologies"> & { posting_text: string; structured: unknown; technologies_missing: boolean }
>

const TAB_STATUSES: Readonly<Record<"ranked" | "skipped" | "all", readonly JobPostingStatus[] | null>> = {
  ranked: ["ranked"],
  skipped: ["excluded", "skipped"],
  all: null,
}

@Injectable()
export class DiscoveryService {
  private readonly logger = new Logger(DiscoveryService.name)
  private readonly inFlight = new Set<Promise<unknown>>()

  constructor(
    private readonly repository: DiscoveryRepository,
    private readonly pipeline: DiscoveryPipeline,
    private readonly evaluator: PostingEvaluator,
    @Inject(CLOCK) private readonly clock: Clock
  ) {}

  async jobSources(): Promise<JobSourcesResponse> {
    const [state, boards, remote] = await Promise.all([
      this.repository.readEmployerListState(),
      this.repository.listEmployerBoards(),
      this.repository.listRemoteBoards(),
    ])
    return {
      employerList: {
        status: state.approved_at === null ? "draft" : "approved",
        approvedAt: state.approved_at?.toISOString() ?? null,
        companies: boards.map((board) => ({
          id: board.id,
          position: board.position,
          company: board.company,
          applicationSystem: board.application_system,
          boardToken: board.board_token,
          boardUrl: boardUrl({ applicationSystem: board.application_system, boardToken: board.board_token }),
          flag: board.flag,
          note: board.note,
        })),
      },
      remoteBoards: remote.map((board) => ({
        key: board.key,
        name: board.name,
        order: board.position,
        verifiedOn: dateOnly(board.verified_on),
        verificationBasis: board.verification_basis,
        enabled: board.enabled,
        available: board.available,
        unavailableReason: board.unavailable_reason,
        attributionName: board.attribution_name,
        attributionUrl: board.attribution_url,
      })),
      scheduledDiscoveryOn: state.approved_at !== null,
    }
  }

  async approveEmployerList(): Promise<JobSourcesResponse> {
    await this.repository.approveEmployerList(this.clock.now())
    return this.jobSources()
  }

  async verifyRemoteBoard(key: string, request: VerifyJobSourceRequest): Promise<JobSourcesResponse> {
    const board = await this.repository.findRemoteBoard(key)
    if (!board) throw new ApiException("not_found")
    if (!board.available) throw new ApiException("job_source_unavailable")
    await this.repository.verifyRemoteBoard(board.key, request.verifiedOn, request.basis.trim())
    return this.jobSources()
  }

  async setRemoteBoardEnabled(key: string, enabled: boolean): Promise<JobSourcesResponse> {
    const board = await this.repository.findRemoteBoard(key)
    if (!board) throw new ApiException("not_found")
    if (enabled && !board.available) throw new ApiException("job_source_unavailable")
    if (enabled && board.verified_on === null) throw new ApiException("job_source_not_verified")
    await this.repository.setRemoteBoardEnabled(board.key, enabled)
    return this.jobSources()
  }

  async listPostings(tab: "ranked" | "skipped" | "all"): Promise<JobPostingsResponse> {
    const [rows, criteria, counts, waiting] = await Promise.all([
      this.repository.listPostings(TAB_STATUSES[tab]),
      this.repository.readCriteria(),
      this.repository.criteriaEmptyStateCounts(),
      this.repository.countWaiting(),
    ])
    const summaries = await this.summaries(rows, criteria)
    const postings = tab === "ranked" ? [...summaries].sort((a, b) => (a.rank ?? 0) - (b.rank ?? 0)) : summaries
    // AC 6.3: from counts over every posting, so the 500-row list limit can't affect it.
    const criteriaEmptyState = counts.ranked === 0 && counts.criteriaSkipped > 0 && !isDefaultCriteria(criteria)
    return { postings, waitingToBeCheckedCount: waiting, criteriaEmptyState }
  }

  async posting(id: string): Promise<JobPostingDetail> {
    const row = await this.repository.findPosting(id)
    if (!row) throw new ApiException("not_found")
    const criteria = await this.repository.readCriteria()
    const [summary] = await this.summaries([row], criteria)
    const [eligibility, match, profile, technologies] = await Promise.all([
      this.repository.findEligibility(id),
      this.repository.findMatch(id),
      this.repository.approvedFacts(),
      this.repository.findTechnologies(id),
    ])
    const entries = new Set(canonicalEntries(criteria.frameworks, criteria.technologies))
    const factText = new Map(careerFacts((profile?.sections ?? []) as StoredSection[]).map((fact) => [fact.id, fact.text]))
    const items = (group: "core" | "mandatory" | "nice_to_have") =>
      (match?.items ?? [])
        .filter((item) => item.group === group)
        .map((item) => ({ text: item.text, factId: item.factId, factText: item.factId === null ? null : (factText.get(item.factId) ?? null) }))
    return {
      ...(summary as JobPostingSummary),
      postingText: row.posting_text,
      // AC 4.4, 3.6: listed whether or not the criterion is on; inCriteria is false when it is off.
      technologies:
        technologies?.map((technology) => ({ name: technology.name, quote: technology.quote, inCriteria: entries.has(normaliseTechnologyName(technology.name)) })) ??
        null,
      employmentType: eligibility?.employment_type ?? null,
      eligibility: eligibility
        ? {
            arrangement: eligibility.arrangement,
            relocationCountry: eligibility.relocation_country,
            rules: eligibility.rules.map((rule) => ({
              rule: rule.rule as "location",
              result: rule.result as "met",
              quote: rule.quote,
            })),
            normalizedMonthlyMaxUsd: eligibility.normalized_monthly_max_usd === null ? null : Number(eligibility.normalized_monthly_max_usd).toFixed(2),
            fxRateDate: dateOnly(eligibility.fx_rate_date),
            evaluatedAt: eligibility.evaluated_at.toISOString(),
          }
        : null,
      match: match
        ? {
            verdict: match.verdict,
            weakReason: match.weak_reason as "unmet_mandatory" | null,
            coveredCount: match.covered_count,
            totalCount: match.total_count,
            thresholdPercent: Math.round(Number(match.threshold) * 100),
            careerProfileVersion: match.career_profile_version,
            coreResponsibilities: items("core"),
            mandatoryPrerequisites: items("mandatory"),
            niceToHave: items("nice_to_have"),
          }
        : null,
    }
  }

  /**
   * AC 3.3: validated, stored once, then evaluated on demand. The evaluation
   * runs after the response, so the dashboard shows "Checking" at once.
   */
  async pasteLink(rawUrl: string): Promise<PasteJobLinkResponse> {
    const check = checkPastedLink(rawUrl)
    if (!check.ok) throw new ApiException(check.code)
    const stored = await this.pipeline.ingestPastedLink(check.url)
    if (stored.evaluate) {
      const task = this.evaluator
        .evaluate(stored.id)
        .catch((error: unknown) => {
          this.logger.error(`Pasted link evaluation failed: ${error instanceof Error ? error.name : "unknown"}`)
        })
        .finally(() => this.inFlight.delete(task))
      this.inFlight.add(task)
    }
    const row = await this.repository.findPosting(stored.id)
    if (!row) throw new ApiException("internal_error")
    const [summary] = await this.summaries([row], await this.repository.readCriteria())
    return { created: stored.created, posting: summary as JobPostingSummary }
  }

  /** Waits for evaluations started by this process. Used by tests. */
  async settled(): Promise<void> {
    await Promise.allSettled([...this.inFlight])
  }

  async eligibilitySettings(): Promise<EligibilitySettings> {
    const settings = await this.repository.readSettings()
    return { hoursCutoff: settings.hoursCutoff, hoursTimeZone: settings.hoursTimeZone }
  }

  async updateEligibilitySettings(request: EligibilitySettings): Promise<EligibilitySettings> {
    if (!isTimeZone(request.hoursTimeZone)) throw new ApiException("bad_request")
    await this.repository.updateHours(request.hoursCutoff, request.hoursTimeZone, this.clock.now())
    return this.eligibilitySettings()
  }

  private async summaries(rows: readonly PostingRow[], criteria: StoredJobCriteria): Promise<JobPostingSummary[]> {
    const technologyCriterionOn = criteria.frameworks.length + criteria.technologies.length > 0
    const ids = rows.map((row) => row.id)
    const [counts, labels, ranked] = await Promise.all([
      this.repository.findMatchCounts(ids),
      this.repository.findUnverifiedLabels(ids),
      rows.some((row) => row.status === "ranked") ? this.repository.rankedForOrdering() : Promise.resolve([]),
    ])
    const countBy = new Map(
      counts.map((row) => [
        row.job_posting_id,
        { coveredCount: row.covered_count, totalCount: row.total_count, thresholdPercent: Math.round(Number(row.threshold) * 100) },
      ])
    )
    const labelsBy = new Map(
      labels.map((row) => [
        row.job_posting_id,
        row.rules.filter((rule) => rule.result === "unverified").map((rule) => rule.rule as "location"),
      ])
    )
    const order = rankPostings(
      ranked.map((row) => ({
        id: row.id,
        family: (row.role_family ?? "other") as RoleFamily,
        coverage: row.total_count === 0 ? 0 : row.covered_count / row.total_count,
        discoveredAt: row.discovered_at,
        fromEmployerBoard: row.origin === "employer_board",
      }))
    )
    const rankBy = new Map(order.map((id, index) => [id, index + 1]))
    return rows.map((row) => ({
      id: row.id,
      title: row.title,
      company: row.company,
      applicationUrl: row.application_url,
      requisitionId: row.requisition_id,
      applicationSystem: row.application_system,
      applyUrl: row.apply_url,
      applyMode: row.apply_mode,
      origin: row.origin,
      attribution: row.attribution_name !== null && row.attribution_url !== null ? { name: row.attribution_name, url: row.attribution_url } : null,
      status: row.status,
      skipReason: row.skip_reason as JobPostingSummary["skipReason"],
      skipDetail: row.skip_detail,
      evaluationFailure: row.evaluation_failure as JobPostingSummary["evaluationFailure"],
      roleFamily: row.role_family as JobPostingSummary["roleFamily"],
      rank: row.status === "ranked" ? (rankBy.get(row.id) ?? null) : null,
      unverifiedLabels: labelsBy.get(row.id) ?? [],
      match: countBy.get(row.id) ?? null,
      // AC 4.5, 3.6: criterion on now, Match evidence exists, no technology data.
      technologiesNotChecked: technologyCriterionOn && countBy.has(row.id) && row.technologies_missing,
      discoveredAt: row.discovered_at.toISOString(),
    }))
  }
}

function dateOnly(value: Date | string | null): string | null {
  if (value === null) return null
  if (typeof value === "string") return value.slice(0, 10)
  return value.toISOString().slice(0, 10)
}

function isTimeZone(zone: string): boolean {
  try {
    new Intl.DateTimeFormat("en-US", { timeZone: zone })
    return true
  } catch {
    return false
  }
}

/** AC 6.3: "differ from the defaults (70%, empty lists)". */
function isDefaultCriteria(criteria: StoredJobCriteria): boolean {
  return (
    criteria.minCoreMatchPercent === DEFAULT_JOB_CRITERIA.minCoreMatchPercent && criteria.frameworks.length === 0 && criteria.technologies.length === 0
  )
}
