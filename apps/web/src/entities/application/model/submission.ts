/**
 * Submission of an Application as the dashboard uses it (CONTEXT.md:
 * Confirmed Submission, Uncertain Submission, Blocked Application, Manual
 * Application, Activation Gate). Mapped from the contract's `Submission`.
 */
import type { Application } from "./application"

export type SubmissionState =
  | "queued"
  | "submit_claimed"
  | "submitting"
  | "confirmed"
  | "uncertain"
  | "blocked"
  | "manual"
  | "not_submitted"
  | "declined"

export type BlockedReason =
  | "missing_approved_answer"
  | "login"
  | "email_verification"
  | "captcha"
  | "assessment"
  | "same_company_review"
  | "declaration"
  | "personal_data_request"
  | "automation_incomplete"

export type BlockedSubReason = "budget" | "redirect" | "submit_attempt" | "value_mismatch"

export type EvidenceKind = "confirmation_page" | "application_id" | "marked_confirmed"

export type SampleState = "awaiting_review" | "approved" | "rejected"

export interface Submission {
  readonly state: SubmissionState | null
  readonly kind: "automatic" | "sample" | null
  readonly attemptNumber: number
  readonly submittedAt: string | null
  readonly submittedWatDay: string | null
  readonly evidence: { readonly kind: EvidenceKind; readonly text: string | null; readonly observedAt: string } | null
  readonly captchaAfterSubmit: boolean
  readonly blocked: {
    readonly reason: BlockedReason
    readonly subReason: BlockedSubReason | null
    /** The backend's detail line, quoting the form's own label. */
    readonly detail: string | null
    readonly at: string | null
  } | null
  readonly queuedForWatDay: string | null
  readonly sample: { readonly state: SampleState; readonly rejectReason: string | null; readonly counts: boolean } | null
  readonly declinedReason: string | null
  readonly manualCompletedAt: string | null
}

export interface SubmissionStatus {
  readonly automaticEnabled: boolean
  readonly gatePassedAt: string | null
  readonly careerProfileApproved: boolean
  readonly existingApplicationsCompletedAt: string | null
  readonly countingSamples: number
  readonly requiredSamples: number
  readonly todayWatDay: string
  readonly todayCount: number
  readonly cap: number
  readonly queuedForTomorrow: number
  readonly globalPaused: boolean
}

export type SampleResultKind = "confirmed" | "uncertain" | "blocked" | "excluded" | "duplicate" | "held" | "not_submitted"

export interface SampleResult {
  readonly result: SampleResultKind
  readonly alreadyDone: boolean
  readonly countingSamples: number
  readonly gatePassedAt: string | null
}

export type SubmissionListView = "blocked" | "uncertain" | "held" | "attention"

/** One row of the Blocked, Uncertain or same-company lists. */
export interface SubmissionRow {
  readonly application: Application
  readonly submission: Submission
}

/** What the gate still needs, in C-GATE-3's order. */
export type GateRequirement = { kind: "career_profile" } | { kind: "existing_applications" } | { kind: "samples"; missing: number }

export function missingGateRequirements(status: SubmissionStatus): GateRequirement[] {
  const missing: GateRequirement[] = []
  if (!status.careerProfileApproved) missing.push({ kind: "career_profile" })
  if (status.existingApplicationsCompletedAt === null) missing.push({ kind: "existing_applications" })
  const samples = Math.max(0, status.requiredSamples - status.countingSamples)
  if (samples > 0) missing.push({ kind: "samples", missing: samples })
  return missing
}

/**
 * The question a Missing Approved Answer block quotes (C-BLOCK-1), read from
 * the backend's detail line. Null for the sensitive, current-salary and
 * gross-salary forms (C-BLOCK-1a to 1c) and for any other text.
 * The contract carries the question only inside `blockedDetail` (FE5-B5).
 */
export function missingAnswerQuestion(detail: string | null): string | null {
  const match = detail ? /^The form asks "(.+)" and you have no Approved Answer for it\. Nothing was guessed\.$/s.exec(detail) : null
  return match ? match[1] : null
}
