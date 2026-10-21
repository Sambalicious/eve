import { z } from "zod"

/**
 * v1.11.0 (slice 7): manual Outcomes (AC 8, AC 9.3) and deleting detailed
 * records (AC 10.3, 10.4). design-spec r4 F9, F10, C-DATA-*, C-OUT-1.
 */
export const outcomeTypeSchema = z.enum(["confirmation", "rejection", "interview_invitation", "request_for_action"])
export type OutcomeTypeValue = z.infer<typeof outcomeTypeSchema>

export const outcomeSchema = z
  .object({
    id: z.uuid(),
    applicationId: z.uuid(),
    type: outcomeTypeSchema,
    /** Always "candidate" in the MVP: "Recorded by you". The assistant records no Outcome (AC 8.3). */
    source: z.literal("candidate"),
    /** Post-MVP Gmail Outcomes only; null in the MVP. Editing the type never changes it (OQ-D15). */
    excerpt: z.string().nullable(),
    createdAt: z.iso.datetime({ offset: true }),
    updatedAt: z.iso.datetime({ offset: true }),
  })
  .strict()
export type Outcome = z.infer<typeof outcomeSchema>

export const applicationOutcomesPath = (applicationId: string) => `/v1/applications/${applicationId}/outcomes`
export const outcomePath = (outcomeId: string) => `/v1/outcomes/${outcomeId}`

export const outcomesResponseSchema = z.object({ outcomes: z.array(outcomeSchema) }).strict()
export type OutcomesResponse = z.infer<typeof outcomesResponseSchema>

export const outcomeRequestSchema = z.object({ type: outcomeTypeSchema }).strict()
export type OutcomeRequest = z.infer<typeof outcomeRequestSchema>

/** Delete detailed records of up to 100 Applications at once (C-CONFIRM-11, C-CONFIRM-12). */
export const DELETE_DETAILS_PATH = "/v1/applications/delete-details"
export const MINIMAL_RECORDS_PATH = "/v1/minimal-records"
export const minimalRecordPath = (applicationId: string) => `/v1/minimal-records/${applicationId}`

export const deleteDetailsRequestSchema = z.object({ applicationIds: z.array(z.uuid()).min(1).max(100) }).strict()
export type DeleteDetailsRequest = z.infer<typeof deleteDetailsRequestSchema>

export const deleteDetailsResponseSchema = z
  .object({
    /** Applications whose detailed records were deleted by this request (C-DATA-4 `{n}`). Already-deleted ones are not counted. */
    deletedCount: z.int().min(0),
  })
  .strict()
export type DeleteDetailsResponse = z.infer<typeof deleteDetailsResponseSchema>

/** What remains after deletion (AC 10.4): it keeps blocking a second Application for the requisition. */
export const minimalRecordSchema = z
  .object({
    applicationId: z.uuid(),
    company: z.string().nullable(),
    applicationUrl: z.string(),
    requisitionId: z.string(),
    /** When the Application was created ("date" in C-DATA-2). */
    createdAt: z.iso.datetime({ offset: true }),
    /** C-DATA-3 `{date}`. */
    detailsDeletedAt: z.iso.datetime({ offset: true }),
    /** The final status, kept for the record: the latest Outcome type if one existed, else the submission or documents state. */
    finalStatus: z.string(),
  })
  .strict()
export type MinimalRecord = z.infer<typeof minimalRecordSchema>

export const minimalRecordsResponseSchema = z.object({ records: z.array(minimalRecordSchema) }).strict()
export type MinimalRecordsResponse = z.infer<typeof minimalRecordsResponseSchema>
