import { Injectable } from "@nestjs/common"
import type { ExtensionFillRequest, ExtensionFillResponse, ExtensionFillUnanswered, ExtensionFillValue } from "@eve/contracts"

import { type AnswerSources, type FormField, answerFor, planAnswers } from "../submission/answer-assignment.js"
import { SubmissionRepository } from "../submission/submission.repository.js"

/** The Application a page matched, as the extension may see it (ADR 0016 response). */
type MatchedApplication = Readonly<{ id: string; company: string | null; roleTitle: string | null }>

/** A page URL as matching compares it: host and path, and the query for the exact try. */
type PageUrl = Readonly<{ host: string; path: string; search: string }>

/**
 * ADR 0016, slice 1: answer the extension's read of the Candidate's own form.
 *
 * The plan is the automatic path's plan: `planAnswers` with the same
 * `loadAnswerSources`, so a label is classified by backend code and a value
 * comes only from the Candidate's Approved Answers, salary answers and
 * settings. This service reads and writes nothing else: no Application state,
 * no attempt, no event, no ledger row. Values are returned to the extension and
 * never logged.
 */
@Injectable()
export class ExtensionService {
  constructor(private readonly submissions: SubmissionRepository) {}

  async fill(request: ExtensionFillRequest): Promise<ExtensionFillResponse> {
    const application = await this.match(request.url)
    if (application === null) return { application: null, values: [], unanswered: [] }
    const sources = await this.submissions.loadAnswerSources(application.id)
    const fields = request.fields.map(toFormField)
    const plan = planAnswers(fields, sources)
    // ADR 0016: documents are not attached in this slice, so a document answer is planned and dropped.
    const values = plan.answers.flatMap((answer): ExtensionFillValue[] => (answer.kind === "value" ? [{ ref: answer.ref, value: answer.value, kind: kindOf(fields, answer.ref) }] : []))
    const blockField = plan.block === null ? null : firstBlockedField(fields, sources)
    const unanswered = [...plan.leftovers.map(({ field }) => ({ ref: field.ref, label: field.label })), ...(blockField === null ? [] : [{ ref: blockField.ref, label: blockField.label }])]
    return { application, values, unanswered: dedupe(unanswered) }
  }

  /**
   * The Session Candidate's own Application for this page: an exact
   * `application_url` match first, then the same host and pathname. A page that
   * matches nothing, including every other Candidate's Application, answers null.
   */
  private match(url: string): Promise<MatchedApplication | null> {
    const wanted = pageUrl(url)
    if (wanted === null) return Promise.resolve(null)
    return this.submissions.run(async (tx, candidateId) => {
      const rows = await tx
        .selectFrom("application")
        .select(["id", "application_url", "company", "role_title"])
        .where("candidate_id", "=", candidateId)
        // A minimal record has no details left to fill from; it is not an Application the Candidate can apply through.
        .where("details_deleted_at", "is", null)
        .orderBy("created_at", "desc")
        .execute()
      let loose: MatchedApplication | null = null
      for (const row of rows) {
        const stored = pageUrl(row.application_url)
        if (stored === null || stored.host !== wanted.host || stored.path !== wanted.path) continue
        const matched = { id: row.id, company: row.company, roleTitle: row.role_title }
        if (stored.search === wanted.search) return matched
        loose ??= matched
      }
      return loose
    })
  }
}

/** The request's field in the shape answer assignment reads. Page text stays page text. */
function toFormField(field: ExtensionFillRequest["fields"][number]): FormField {
  return { ref: field.ref, label: field.label, kind: field.kind, required: field.required, ...(field.options === undefined ? {} : { options: field.options }) }
}

/** The value's control kind: the extension read it, so the response repeats it rather than guessing. */
function kindOf(fields: readonly FormField[], ref: string): ExtensionFillRequest["fields"][number]["kind"] {
  return fields.find((field) => field.ref === ref)?.kind ?? "text"
}

/**
 * The field that ended the plan. `planAnswers` stops at the first hard block,
 * and `answerFor` is deterministic, so the first field that assigns a reason is
 * the block's field and carries the ref the response needs.
 */
function firstBlockedField(fields: readonly FormField[], sources: AnswerSources): FormField | null {
  for (const field of fields) {
    const outcome = answerFor(field, sources)
    if (typeof outcome === "object" && "reason" in outcome) return field
  }
  return null
}

/** A field is answered or unanswered, never both; the response lists each ref once. */
function dedupe(unanswered: readonly ExtensionFillUnanswered[]): ExtensionFillUnanswered[] {
  const seen = new Set<string>()
  return unanswered.filter((item) => {
    if (seen.has(item.ref)) return false
    seen.add(item.ref)
    return true
  })
}

/**
 * How matching compares a URL (ADR 0016). Host and pathname decide whether a
 * page is the Application; the host's case, a trailing slash and the fragment
 * never do. The query makes an exact match (same host, path and query) win over
 * the same page with a different query. `www.` is dropped too, as
 * `normaliseApplicationUrl` drops it from the stored URL. Anything that is not
 * an http(s) URL matches nothing.
 */
function pageUrl(raw: string): PageUrl | null {
  let url: URL
  try {
    url = new URL(raw)
  } catch {
    return null
  }
  if (url.protocol !== "https:" && url.protocol !== "http:") return null
  const path = url.pathname.replace(/\/+$/, "") || "/"
  return { host: url.hostname.toLowerCase().replace(/^www\./, ""), path, search: url.search }
}
