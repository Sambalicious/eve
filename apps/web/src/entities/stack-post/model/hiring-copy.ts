/**
 * EPIC-0007 copy deck (`copy-deck.r1.md`), keyed by slot ID: the strings the
 * Hiring view uses so far (view frame and Check this job, Phase 2). Strings are
 * exact; fixed strings match the PRD byte for byte. "Check link", "Checking…",
 * C-LINK-*, C-VAL-LINK-* and C-ERR-2 are reused from the paste form unchanged.
 */
export const hiringCopy = {
  // View frame
  /** C-HP-VIEW-STACK. */
  viewStack: "Stack posts",
  /** C-HP-VIEW-HIRING. */
  viewHiring: "Hiring",
  /** C-HP-VIEWS-SR. */
  viewsSr: "Stack posts views",
  /** C-HP-DOC-TITLE. */
  docTitle: "Hiring · Stack posts",

  // Check this job
  /** C-HP-CHECK-TITLE. */
  checkTitle: "Check this job",
  /** C-HP-CHECK-HELP: only while C-HP-HINT is on screen (Phase 1). */
  checkHelp:
    "Paste the employer's application link from the post, not the LinkedIn post link. Eve checks that job with your usual rules.",
  /** C-HP-CHECK-HELP-SOLO: whenever C-HP-HINT is not on screen. */
  checkHelpSolo:
    "Eve can't check pay, hours or sponsorship in a LinkedIn post. Paste the employer's application link from the post, not the post link. Eve checks that job with your usual rules.",
  /** C-HP-CHECK-URL-LABEL. */
  checkUrlLabel: "Application link",
  /** C-HP-CHECK-CREATED. */
  checkCreated: "Job Posting saved.",
  /** C-HP-CHECK-VIEW. */
  checkView: "View it",
  /** C-HP-LI-WARN. */
  linkedInWarning:
    "Eve can't read LinkedIn, so this link will be saved as not supported. Paste the employer's application link if the post has one.",
  /** C-HP-LI-WARN-SEND. */
  linkedInSend: "Save it anyway",
} as const
