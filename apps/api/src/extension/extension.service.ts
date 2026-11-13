import { Inject, Injectable } from "@nestjs/common"
import type { ExtensionFillRequest, ExtensionFillResponse, ExtensionFillUnanswered, ExtensionFillValue } from "@eve/contracts"

import { ApiException } from "../http/api-exception.js"
import { CLOCK, type Clock } from "../shared/clock.js"
import { type FormField, answerFor } from "../submission/answer-assignment.js"
import { type MatchedApplicationRow, SubmissionRepository } from "../submission/submission.repository.js"
import { FillRateLimiter } from "./fill-rate-limit.js"

/**
 * ADR 0016, slice 1: answer the extension's read of the Candidate's own form.
 *
 * Each field is classified by the automatic path's `answerFor`, with the same
 * `loadAnswerSources`, so a label is classified by backend code and a value
 * comes only from the Candidate's Approved Answers, salary answers and
 * settings. The plan never stops at the first hard block: every field is
 * visited, a value is returned with its control's kind, and a field that cannot
 * be answered (a hard block or a leftover) is listed with the reason the
 * Candidate needs to see. This service reads and writes nothing else: no
 * Application state, no attempt, no event, no ledger row. Values are returned
 * to the extension and never logged.
 */
@Injectable()
export class ExtensionService {
  private readonly limiter = new FillRateLimiter()

  constructor(
    private readonly submissions: SubmissionRepository,
    @Inject(CLOCK) private readonly clock: Clock
  ) {}

  async fill(request: ExtensionFillRequest, candidateId: string): Promise<ExtensionFillResponse> {
    // A fill reads the page and runs the answer rules; the Candidate's own session bounds it to 30 a minute.
    const retryAfter = this.limiter.check(candidateId, this.clock.now().getTime())
    if (retryAfter > 0) throw new ApiException("too_many_requests", undefined, undefined, retryAfter)
    const matched = await this.submissions.matchApplication(request.url)
    if (matched === null) return { application: null, values: [], unanswered: [] }
    const application = toApplication(matched)
    const sources = await this.submissions.loadAnswerSources(application.id)
    const values: ExtensionFillValue[] = []
    const unanswered: ExtensionFillUnanswered[] = []
    for (const field of request.fields.map(toFormField)) {
      const outcome = answerFor(field, sources)
      if (outcome === "skip") continue
      if ("leftover" in outcome) {
        unanswered.push({ ref: field.ref, label: field.label, detail: outcome.leftover.detail })
        continue
      }
      if ("reason" in outcome) {
        unanswered.push({ ref: field.ref, label: field.label, detail: outcome.detail })
        continue
      }
      // ADR 0016: documents are not attached in this slice, so a document answer is dropped.
      if (outcome.kind === "value") values.push({ ref: outcome.ref, value: outcome.value, kind: field.kind })
    }
    return { application, values, unanswered }
  }
}

/** The request's field in the shape answer assignment reads. Page text stays page text. */
function toFormField(field: ExtensionFillRequest["fields"][number]): FormField {
  return {
    ref: field.ref,
    label: field.label,
    kind: field.kind,
    required: field.required,
    ...(field.options === undefined ? {} : { options: field.options }),
    ...(field.combobox === undefined ? {} : { combobox: field.combobox }),
  }
}

/** The response's Application shape (contract `extensionFillApplicationSchema`). */
function toApplication(matched: MatchedApplicationRow): NonNullable<ExtensionFillResponse["application"]> {
  return { id: matched.id, company: matched.company, roleTitle: matched.role_title }
}
