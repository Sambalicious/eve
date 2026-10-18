import type { ResumeRefusalReason } from "@job-assistant/contracts"

const BY_INTERNAL_REASON: Readonly<Record<string, ResumeRefusalReason>> = {
  too_many_pages: "pages",
  too_long: "characters",
  too_much_text: "characters",
  // The child's text output is capped at 1 MB, far above 60,000 characters.
  output_limit: "characters",
  too_many_entries: "docx_limits",
  too_large_uncompressed: "docx_limits",
  compression_ratio: "docx_limits",
  timeout: "parse_limits",
  memory_limit: "parse_limits",
  heap_limit: "parse_limits",
  // A child that never finished loading is a server-side fault, not the file's;
  // it is still reported as a parse limit so the Candidate is told nothing was sent.
  startup_timeout: "parse_limits",
}

/**
 * The contract reason for an extraction refusal. Anything not named above means
 * the file had no text the parsers could read (too short, not a real DOCX, a PDF
 * pdf.js rejects, or a child that crashed), which is `no_text`.
 */
export function refusalReasonFor(internalReason: string): ResumeRefusalReason {
  return BY_INTERNAL_REASON[internalReason] ?? "no_text"
}
