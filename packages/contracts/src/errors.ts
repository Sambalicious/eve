import { z } from "zod"

/** Machine-readable error codes returned by every /v1 endpoint. */
export const apiErrorCodeSchema = z.enum([
  "unauthenticated",
  "session_expired",
  "csrf_invalid",
  "not_found",
  "service_unavailable",
  "internal_error",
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
