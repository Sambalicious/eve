import { z } from "zod"

import { normaliseTechnologyName } from "./technology-names.js"

/**
 * v1.12.0 (EPIC-0004): the Candidate's Job criteria. `GET` and `PUT`; the PUT
 * needs the CSRF header. No version precondition: the last successful save
 * wins (AC 1.4). `version` is read-only and increments on every save (AC 5.7).
 */
export const JOB_CRITERIA_PATH = "/v1/candidate-settings/job-criteria"

/** AC 3.1, checked after trimming: Unicode letters, ASCII digits, U+0020 space and `. + # - / _`. */
export const JOB_CRITERIA_ENTRY_PATTERN = /^[\p{L}0-9 .+#\-/_]+$/u
export const JOB_CRITERIA_ENTRY_MAX_LENGTH = 40
export const JOB_CRITERIA_LIST_MAX_ENTRIES = 20
/** The migrated and default criteria (AC 1.2, 2.1, 6.3). */
export const DEFAULT_JOB_CRITERIA = Object.freeze({ minCoreMatchPercent: 70, frameworks: [], technologies: [] })

export const jobCriteriaListNames = ["frameworks", "technologies"] as const
export type JobCriteriaListName = (typeof jobCriteriaListNames)[number]

/**
 * AC 3.1 plus decision O3 (CR-01), for a trimmed entry: only allowed
 * characters, and at least one letter or digit left after normalisation. So
 * ".", "-" and "_" are refused: they normalise to "", which no posting can
 * match. Both refusals are `entry_disallowed_characters`.
 */
export function isAllowedJobCriteriaEntry(trimmed: string): boolean {
  return JOB_CRITERIA_ENTRY_PATTERN.test(trimmed) && /[\p{L}\p{N}]/u.test(normaliseTechnologyName(trimmed))
}

const entry = z
  .string()
  .trim()
  .min(1)
  .max(JOB_CRITERIA_ENTRY_MAX_LENGTH)
  .superRefine((value, ctx) => {
    if (value === "" || isAllowedJobCriteriaEntry(value)) return
    ctx.addIssue({ code: "invalid_format", format: "regex", pattern: JOB_CRITERIA_ENTRY_PATTERN.source, message: "entry_disallowed_characters", input: value })
  })
const list = z.array(entry).max(JOB_CRITERIA_LIST_MAX_ENTRIES)

export type DuplicateEntry = Readonly<{ list: JobCriteriaListName; /** 1-based position of the later entry. */ position: number }>

/**
 * AC 3.3 / 3.7: the later of two entries with equal normalised forms, within
 * one list or across both. Frameworks come before technologies. Entries that
 * are not strings are ignored here (they fail their own check). An empty
 * normalised form counts like any other, as api-contract.r2 states.
 */
export function findDuplicateEntries(lists: Readonly<Record<JobCriteriaListName, unknown>>): DuplicateEntry[] {
  const seen = new Set<string>()
  const duplicates: DuplicateEntry[] = []
  for (const name of jobCriteriaListNames) {
    const entries = lists[name]
    if (!Array.isArray(entries)) continue
    entries.forEach((value: unknown, index) => {
      if (typeof value !== "string") return
      const normalised = normaliseTechnologyName(value)
      if (seen.has(normalised)) duplicates.push({ list: name, position: index + 1 })
      else seen.add(normalised)
    })
  }
  return duplicates
}

export const jobCriteriaRequestSchema = z
  .object({ minCoreMatchPercent: z.int().min(1).max(100), frameworks: list, technologies: list })
  .strict()
  .superRefine((value, ctx) => {
    for (const duplicate of findDuplicateEntries(value)) {
      ctx.addIssue({ code: "custom", message: "duplicate_entry", path: [duplicate.list, duplicate.position - 1] })
    }
  })
export type JobCriteriaRequest = z.infer<typeof jobCriteriaRequestSchema>

export const jobCriteriaResponseSchema = z
  .object({
    minCoreMatchPercent: z.int().min(1).max(100),
    /** Trimmed, as typed, in the order saved. */
    frameworks: z.array(z.string()),
    technologies: z.array(z.string()),
    /** Read-only criteria version (AC 5.7). Every successful save adds 1. */
    version: z.int().positive(),
  })
  .strict()
export type JobCriteriaResponse = z.infer<typeof jobCriteriaResponseSchema>

export const jobCriteriaFieldSchema = z.enum(["minCoreMatchPercent", "frameworks", "technologies"])
export const jobCriteriaFieldProblemSchema = z.enum([
  "invalid",
  "too_many_entries",
  "entry_empty",
  "entry_too_long",
  "entry_disallowed_characters",
  "duplicate_entry",
])

/** One field-level error on `400 bad_request` from `PUT /v1/candidate-settings/job-criteria`. */
export const fieldErrorSchema = z
  .object({
    field: jobCriteriaFieldSchema,
    /** 1-based list position; null means the whole field. */
    position: z.int().positive().nullable(),
    problem: jobCriteriaFieldProblemSchema,
  })
  .strict()
export type FieldError = z.infer<typeof fieldErrorSchema>
