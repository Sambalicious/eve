/**
 * EPIC-0012 Revision 1, R6: two printed lines are the same when they differ only in case, spacing or
 * one trailing full stop. The density repair and the claim fallback share this test, so one entry's
 * bullets never print the same text twice.
 */
export function sameLine(a: string, b: string): boolean {
  return canonical(a) === canonical(b)
}

/** Trim, collapse whitespace, drop one trailing full stop, fold case. */
function canonical(text: string): string {
  return text.trim().replace(/\s+/g, " ").replace(/\.$/, "").toLowerCase()
}
