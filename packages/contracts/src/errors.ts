import { z } from "zod"

/** Machine-readable error codes returned by every /v1 endpoint. */
export const apiErrorCodeSchema = z.enum([
  "unauthenticated",
  "session_expired",
  "csrf_invalid",
  "not_found",
  "service_unavailable",
  "internal_error",
  // v1.1.0: client errors (CR-05, SEC-006)
  "bad_request",
  "unsupported_media_type",
  "payload_too_large",
  // v1.1.0: AI provider, Career Profile, Approved Answers
  "ai_provider_not_approved",
  "resume_file_invalid",
  "resume_unreadable",
  "resume_drafting_in_progress",
  // v1.2.0: QA-F2
  "resume_storage_unavailable",
  "career_profile_draft_exists",
  "ai_provider_not_configured",
  "career_profile_fact_empty",
  "approved_answer_value_empty",
  "approved_answer_question_empty",
  "approved_answer_exists",
])
export type ApiErrorCode = z.infer<typeof apiErrorCodeSchema>

/** The single error envelope used across the API. It never carries domain data. */
export const apiErrorResponseSchema = z
  .object({
    error: z
      .object({
        code: apiErrorCodeSchema,
        message: z.string(),
      })
      .strict(),
  })
  .strict()
export type ApiErrorResponse = z.infer<typeof apiErrorResponseSchema>
