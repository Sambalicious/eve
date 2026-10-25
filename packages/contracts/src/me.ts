import { z } from "zod"

/** EPIC-0002 A2 (contract v1.19.0): the session Candidate's own facts. */
export const ME_PATH = "/v1/me"

/**
 * The EPIC-0001 features EPIC-0002 converts one slice at a time (architecture
 * r3/r4 "Fail closed before conversion"): `spend` in slice D, `submission` in
 * slice E, `notifications` in slice F.
 */
export const convertedFeatureSchema = z.enum(["submission", "notifications", "spend"])
export type ConvertedFeature = z.infer<typeof convertedFeatureSchema>

/** `available` for the Operator, or for anyone once the feature's converting slice has shipped. */
export const capabilitySchema = z.enum(["available", "not_yet"])
export type Capability = z.infer<typeof capabilitySchema>

/**
 * Body of `GET /v1/me` in A2. Later slices add the onboarding, consent, AI terms
 * and preferences fields; a client must ignore keys it does not know.
 */
export const meResponseSchema = z
  .object({
    candidateId: z.uuid(),
    email: z.string().nullable(),
    isOperator: z.boolean(),
    capabilities: z
      .object({
        submission: capabilitySchema,
        notifications: capabilitySchema,
        spend: capabilitySchema,
      })
      .strict(),
  })
  .strict()
export type MeResponse = z.infer<typeof meResponseSchema>
