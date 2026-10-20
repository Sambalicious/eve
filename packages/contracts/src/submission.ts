import { z } from "zod"

import { applicationSummarySchema } from "./documents.js"

/** v1.6.0 (slice 5): submission, Activation Gate, daily cap, existing applications. */
export const SUBMISSION_STATUS_PATH = "/v1/submission/status"
export const AUTOMATIC_SUBMISSION_PATH = "/v1/submission/automatic"
export const EXISTING_APPLICATIONS_PATH = "/v1/existing-applications"
export const EXISTING_APPLICATIONS_COMPLETE_PATH = "/v1/existing-applications/complete"
export const sampleRequestPath = (id: string) => `/v1/applications/${id}/sample`
export const sampleApprovePath = (id: string) => `/v1/applications/${id}/sample/approve`
export const sampleRejectPath = (id: string) => `/v1/applications/${id}/sample/reject`
export const queueApplicationPath = (id: string) => `/v1/applications/${id}/queue`
export const markConfirmedPath = (id: string) => `/v1/applications/${id}/mark-confirmed`
export const markNotSubmittedPath = (id: string) => `/v1/applications/${id}/mark-not-submitted`
export const manualCompletePath = (id: string) => `/v1/applications/${id}/manual-complete`
export const sameCompanyApprovePath = (id: string) => `/v1/applications/${id}/same-company/approve`
export const sameCompanyDeclinePath = (id: string) => `/v1/applications/${id}/same-company/decline`

export const DAILY_AUTOMATIC_CAP = 5
export const REQUIRED_SAMPLES = 5
export const REASON_MAX = 500

export const submissionStateSchema = z.enum([
  /** Waiting for an automatic slot (today or `queuedForWatDay`). */
  "queued",
  /** A slot is claimed and the form is being filled. Nothing has been sent. */
  "submit_claimed",
  /** The backend's single submit click is committed or in flight. */
  "submitting",
  /** Confirmed Submission: confirmation page, application ID, or the Candidate's mark. */
  "confirmed",
  /** Uncertain Submission: submitted, no evidence. Never retried automatically. */
  "uncertain",
  /** Blocked Application: see `blockedReason`. */
  "blocked",
  /** Manual Application: completed by the Candidate. */
  "manual",
  /** The Candidate marked an Uncertain Submission not submitted (sample: no further attempt), or a sample was a duplicate. */
  "not_submitted",
  /** A same-company review the Candidate declined. */
  "declined",
])
export type SubmissionStateValue = z.infer<typeof submissionStateSchema>

/** AC 7.2: the nine Blocked reasons (design-spec C-BLOCK-1 to C-BLOCK-10). */
export const blockedReasonSchema = z.enum([
  "missing_approved_answer",
  "login",
  "email_verification",
  "captcha",
  "assessment",
  "same_company_review",
  "declaration",
  "personal_data_request",
  "automation_incomplete",
])
export type BlockedReasonValue = z.infer<typeof blockedReasonSchema>

/** Sub-reason of `automation_incomplete` (C-BLOCK-10a to 10d); null when none applies. */
export const blockedSubReasonSchema = z.enum(["budget", "redirect", "submit_attempt", "value_mismatch"])

export const submissionSchema = z
  .object({
    /** Null: the Application has not entered submission (documents only, or a sample awaiting review). */
    state: submissionStateSchema.nullable(),
    kind: z.enum(["automatic", "sample"]).nullable(),
    /** 1 for the first attempt, 2 for the fresh attempt after "not submitted" (C-UNC-8). */
    attemptNumber: z.int().nonnegative(),
    submittedAt: z.iso.datetime({ offset: true }).nullable(),
    /** WAT day (YYYY-MM-DD) the submission counts against. */
    submittedWatDay: z.iso.date().nullable(),
    evidence: z
      .object({ kind: z.enum(["confirmation_page", "application_id", "marked_confirmed"]), text: z.string().nullable(), observedAt: z.iso.datetime({ offset: true }) })
      .strict()
      .nullable(),
    captchaAfterSubmit: z.boolean(),
    blockedReason: blockedReasonSchema.nullable(),
    blockedSubReason: blockedSubReasonSchema.nullable(),
    /** The Candidate-facing detail line, quoting the form's label (C-BLOCK-*), or null. Never an Approved Answer value. */
    blockedDetail: z.string().nullable(),
    blockedAt: z.iso.datetime({ offset: true }).nullable(),
    /** Set when the cap refused today's slot: the WAT day it is queued for (C-CAP-3). */
    queuedForWatDay: z.iso.date().nullable(),
    sample: z
      .object({
        state: z.enum(["awaiting_review", "approved", "rejected"]),
        rejectReason: z.string().nullable(),
        /** True once it reached Confirmed or Uncertain Submission; false again after "not submitted". */
        counts: z.boolean(),
      })
      .strict()
      .nullable(),
    declinedReason: z.string().nullable(),
    manualCompletedAt: z.iso.datetime({ offset: true }).nullable(),
  })
  .strict()
export type Submission = z.infer<typeof submissionSchema>

export const submissionStatusSchema = z
  .object({
    automaticEnabled: z.boolean(),
    gatePassedAt: z.iso.datetime({ offset: true }).nullable(),
    careerProfileApproved: z.boolean(),
    existingApplicationsCompletedAt: z.iso.datetime({ offset: true }).nullable(),
    /** Samples counting toward the five (C-GATE-3, C-GATE-5). */
    countingSamples: z.int().nonnegative(),
    requiredSamples: z.literal(REQUIRED_SAMPLES),
    todayWatDay: z.iso.date(),
    /** Automatic submissions counted against today (may exceed the cap after a late confirmation, C-CAP-7). */
    todayCount: z.int().nonnegative(),
    cap: z.literal(DAILY_AUTOMATIC_CAP),
    queuedForTomorrow: z.int().nonnegative(),
    globalPaused: z.boolean(),
  })
  .strict()
export type SubmissionStatus = z.infer<typeof submissionStatusSchema>

export const setAutomaticRequestSchema = z.object({ enabled: z.boolean() }).strict()

export const reasonRequestSchema = z.object({ reason: z.string() }).strict()

/** POST sample/approve result (C-SAMPLE-1 to C-SAMPLE-5). `alreadyDone` is true when a second request found the first result. */
export const sampleResultSchema = z
  .object({
    result: z.enum(["confirmed", "uncertain", "blocked", "excluded", "duplicate", "held", "not_submitted"]),
    alreadyDone: z.boolean(),
    countingSamples: z.int().nonnegative(),
    gatePassedAt: z.iso.datetime({ offset: true }).nullable(),
  })
  .strict()
export type SampleResult = z.infer<typeof sampleResultSchema>

export const existingApplicationSchema = z
  .object({
    id: z.uuid(),
    company: z.string(),
    roleTitle: z.string(),
    applicationUrl: z.string(),
    requisitionId: z.string().nullable(),
    appliedOn: z.iso.date(),
    createdAt: z.iso.datetime({ offset: true }),
  })
  .strict()
export type ExistingApplication = z.infer<typeof existingApplicationSchema>

/** Field checks in order; the first empty field gives its C-VAL-EXIST-1 message as `existing_application_field_empty`. */
export const createExistingApplicationRequestSchema = z
  .object({
    company: z.string(),
    roleTitle: z.string(),
    applicationUrl: z.string(),
    requisitionId: z.string().nullable().optional(),
    appliedOn: z.string(),
  })
  .strict()
export type CreateExistingApplicationRequest = z.infer<typeof createExistingApplicationRequestSchema>

export const existingApplicationsResponseSchema = z
  .object({ applications: z.array(existingApplicationSchema), completedAt: z.iso.datetime({ offset: true }).nullable() })
  .strict()
export type ExistingApplicationsResponse = z.infer<typeof existingApplicationsResponseSchema>

export const createExistingApplicationResponseSchema = z.object({ created: z.boolean(), application: existingApplicationSchema }).strict()

/**
 * v1.6.1: `GET /v1/submissions?view=…`, one request for the Blocked, Uncertain
 * and same-company review lists (each row has the Application summary and its
 * Submission), so the dashboard does not fetch `…/submission` per row.
 */
export const SUBMISSIONS_PATH = "/v1/submissions"
export const submissionListViewSchema = z.enum([
  /** Blocked Applications except same-company review holds. */
  "blocked",
  /** Uncertain Submissions. */
  "uncertain",
  /** Same-company review holds (`blockedReason: same_company_review`). */
  "held",
  /** All three, for the dashboard's attention list. */
  "attention",
])
export type SubmissionListView = z.infer<typeof submissionListViewSchema>
export const submissionsPath = (view: SubmissionListView) => `${SUBMISSIONS_PATH}?view=${view}`

export const submissionListRowSchema = z.object({ application: applicationSummarySchema, submission: submissionSchema }).strict()
export type SubmissionListRow = z.infer<typeof submissionListRowSchema>
export const submissionListResponseSchema = z.object({ rows: z.array(submissionListRowSchema) }).strict()
export type SubmissionListResponse = z.infer<typeof submissionListResponseSchema>
