import { Inject, Injectable, Logger } from "@nestjs/common"

import { ModelGateway } from "../ai/model-gateway.js"
import type { StoredSection } from "../db/schema.js"
import { CLOCK, type Clock } from "../shared/clock.js"
import { DiscoveryRepository } from "./discovery.repository.js"
import { FX_RATES } from "./fx-rates.js"
import {
  type CareerFact,
  POSTING_EXTRACTION_MAX_OUTPUT_TOKENS,
  POSTING_EXTRACTION_PURPOSE,
  POSTING_EXTRACTION_SYSTEM_PROMPT,
  POSTING_EXTRACTION_TIMEOUT_MS,
  buildExtractionPrompt,
  postingExtractionSchema,
} from "./posting-extraction.js"
import { decidePosting } from "./posting-verdict.js"
import type { StructuredFields } from "./rules/eligibility.js"
import { RULE_NAMES } from "./rules/rule-result.js"
import { EMPTY_STRUCTURED } from "./sources/discovered-posting.js"

export type EvaluationResult = "evaluated" | "waiting" | "failed" | "not_claimed"

/**
 * Evaluates one stored Job Posting (architecture r1, `evaluate.posting`): one
 * metered ModelGateway call behind the provider approval gate, then every
 * decision in code. During the cost pause nothing is sent; the posting waits
 * (Candidate decision r3, 2026-10-17). A global pause alone does not stop
 * evaluation (r3: pasted links are evaluated and queued).
 */
@Injectable()
export class PostingEvaluator {
  private readonly logger = new Logger(PostingEvaluator.name)

  constructor(
    private readonly repository: DiscoveryRepository,
    private readonly gateway: ModelGateway,
    @Inject(CLOCK) private readonly clock: Clock
  ) {}

  async evaluate(postingId: string): Promise<EvaluationResult> {
    const control = await this.repository.readControl()
    if (control.cost_paused) {
      await this.repository.markWaiting(postingId)
      return "waiting"
    }
    if (!(await this.repository.moveToChecking(postingId, ["checking", "waiting_to_be_checked", "evaluation_failed"]))) {
      return "not_claimed"
    }
    const posting = await this.repository.findPosting(postingId)
    if (!posting) return "not_claimed"
    const profile = await this.repository.approvedFacts()
    if (!profile) {
      await this.repository.markFailed(postingId, "no_career_profile", this.clock.now())
      return "failed"
    }
    const facts = careerFacts(profile.sections)
    try {
      const result = await this.gateway.generateObject({
        purpose: POSTING_EXTRACTION_PURPOSE,
        system: POSTING_EXTRACTION_SYSTEM_PROMPT,
        prompt: buildExtractionPrompt(posting.posting_text, facts),
        schema: postingExtractionSchema,
        maxOutputTokens: POSTING_EXTRACTION_MAX_OUTPUT_TOKENS,
        timeoutMs: POSTING_EXTRACTION_TIMEOUT_MS,
        jobPostingId: postingId,
        cost: { action: "Eligibility and Match check" },
      })
      if (!result.ok && result.failure === "cost_paused") {
        // cost-ceiling.feature @r4: the link stays saved and unevaluated until the cost pause ends.
        await this.repository.markWaiting(postingId)
        return "waiting"
      }
      if (!result.ok) {
        await this.repository.markFailed(postingId, result.failure, this.clock.now())
        return "failed"
      }
      const settings = await this.repository.readSettings()
      const evaluatedAt = this.clock.now()
      const verdict = decidePosting({
        title: posting.title,
        postingText: posting.posting_text,
        structured: structuredOf(posting.structured),
        extraction: result.object,
        approvedFactIds: new Set(facts.map((fact) => fact.id)),
        matchThreshold: settings.matchThreshold,
        hours: { hoursCutoff: settings.hoursCutoff, hoursTimeZone: settings.hoursTimeZone },
        rates: FX_RATES,
        evaluatedOn: evaluatedAt,
      })
      const { rules } = verdict.eligibility
      await this.repository.recordEvaluation(postingId, {
        status: verdict.status,
        skipReason: verdict.skipReason,
        skipDetail: verdict.skipDetail,
        roleFamily: verdict.roleFamily,
        eligibility: {
          arrangement: verdict.eligibility.arrangement,
          relocationCountry: verdict.eligibility.relocationCountry,
          employmentType: verdict.eligibility.employmentType,
          rules: RULE_NAMES.map((rule) => ({ rule, result: rules[rule].result, quote: rules[rule].quote })),
          eligible: verdict.decision.eligible,
          normalizedMonthlyMaxUsd: rules.pay.normalizedMonthlyMaxUsd,
          fxRateDate: rules.pay.fxRateDate,
        },
        match: {
          careerProfileVersion: profile.version,
          verdict: verdict.match.verdict,
          weakReason: verdict.match.weakReason,
          coveredCount: verdict.match.coveredCount,
          totalCount: verdict.match.totalCount,
          threshold: verdict.match.threshold,
          items: [
            ...verdict.match.core.map((item) => ({ group: "core" as const, ...item })),
            ...verdict.match.mandatory.map((item) => ({ group: "mandatory" as const, ...item })),
            ...verdict.match.niceToHave.map((item) => ({ group: "nice_to_have" as const, ...item })),
          ],
        },
        evaluatedAt,
      })
      return "evaluated"
    } catch (error) {
      this.logger.error(`Evaluating posting ${postingId} failed: ${error instanceof Error ? error.name : "unknown"}`)
      await this.repository.markFailed(postingId, "provider_error", this.clock.now()).catch(() => undefined)
      return "failed"
    }
  }
}

export function careerFacts(sections: readonly StoredSection[]): CareerFact[] {
  return sections.flatMap((section) => section.facts.map((fact) => ({ id: fact.id, text: fact.text })))
}

function structuredOf(value: Record<string, unknown>): StructuredFields {
  return { ...EMPTY_STRUCTURED, ...(value as Partial<StructuredFields>) }
}
