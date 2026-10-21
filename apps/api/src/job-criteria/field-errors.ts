import { type FieldError, jobCriteriaFieldSchema } from "@eve/contracts"
import type { z } from "zod"

type Issue = z.core.$ZodIssue

/**
 * Maps Zod issues from `jobCriteriaRequestSchema` to the contract's
 * `fieldErrors` (architecture "Field-level errors"). Returns an empty list when
 * the problem cannot be named by field: a body that is not an object, or an
 * unknown key (`baseVersion` included), gets a plain `bad_request`. Values are
 * never echoed. One error per field and position: the first problem found.
 */
export function jobCriteriaFieldErrors(body: unknown, issues: readonly Issue[]): FieldError[] {
  if (typeof body !== "object" || body === null || Array.isArray(body)) return []
  if (issues.some((issue) => issue.code === "unrecognized_keys" || issue.path.length === 0)) return []
  const errors: FieldError[] = []
  const seen = new Set<string>()
  for (const issue of issues) {
    const error = toFieldError(issue)
    if (!error) return []
    const key = `${error.field}:${error.position ?? ""}`
    if (seen.has(key)) continue
    seen.add(key)
    errors.push(error)
  }
  return errors
}

function toFieldError(issue: Issue): FieldError | null {
  const [head, index] = issue.path
  const field = jobCriteriaFieldSchema.safeParse(head)
  if (!field.success) return null
  if (field.data === "minCoreMatchPercent") return { field: field.data, position: null, problem: "invalid" }
  if (index === undefined) {
    return { field: field.data, position: null, problem: issue.code === "too_big" ? "too_many_entries" : "invalid" }
  }
  if (typeof index !== "number") return null
  return { field: field.data, position: index + 1, problem: entryProblem(issue) }
}

function entryProblem(issue: Issue): FieldError["problem"] {
  switch (issue.code) {
    case "too_small":
      return "entry_empty"
    case "too_big":
      return "entry_too_long"
    case "invalid_format":
      return "entry_disallowed_characters"
    case "custom":
      return issue.message === "duplicate_entry" ? "duplicate_entry" : "invalid"
    default:
      return "invalid"
  }
}
