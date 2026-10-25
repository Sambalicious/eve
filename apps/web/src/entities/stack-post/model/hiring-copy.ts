const NEW_TAB = "(opens in a new tab)"

/**
 * EPIC-0007 copy deck (`copy-deck.r1.md`), keyed by slot ID: the strings the
 * Hiring view uses so far (view frame, Hiring search links (Phase 1) and Check
 * this job (Phase 2)). Strings are exact; fixed strings match the PRD byte for
 * byte. "Check link", "Checking…", C-LINK-*, C-VAL-LINK-* and C-ERR-2 are
 * reused from the paste form unchanged; C-SP-GROUP-N, C-SP-NEWTAB,
 * C-SP-ALERTQ-OPEN, C-SP-COPY, C-SP-COPIED and C-SP-COPY-ERR from `stackPostsCopy`.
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

  // Hiring search links (Phase 1)
  /** C-HP-LINKS-TITLE. */
  linksTitle: "Hiring search links",
  /** C-HP-LINKS-EDIT. */
  linksEdit: "Change job criteria",
  /** C-HP-HINT: must not be shortened. */
  hint: "Search hints for LinkedIn and Google. Results will include posts that don't fit. Eve can't check pay, hours or sponsorship from a search or post.",
  /** C-HP-HINT-LINK, to `#check-this-job`. */
  hintLink: "Paste job links in Check this job",
  /** C-HP-FAMILY-LABEL. */
  familyLabel: "Role family",
  /** C-HP-FAMILY-SINGLE. */
  familySingle: (family: string) => `Role family: ${family}`,
  /** C-HP-LIVE-FAMILY. */
  liveFamily: (family: string) => `Links now search for ${family} roles.`,
  /** C-HP-TITLES-LABEL. */
  titlesLabel: "Job titles",
  /** C-HP-TITLES-VALUE: each phrase in straight double quotes, joined by ", ". */
  titlesValue: (phrases: readonly string[]) => phrases.map((phrase) => `"${phrase}"`).join(", "),
  /** C-HP-HINTS-LABEL. */
  hintsLabel: "Plus any of",
  /** C-HP-HINTS-VALUE: AC 2.5 order, unquoted, joined by ", ". */
  hintsValue: (terms: readonly string[]) => terms.join(", "),
  /** C-HP-GROUP-ANY. */
  groupAny: "Any technology",
  /** C-HP-ANYTECH-NOTE. */
  anyTechNote: "No frameworks or technologies saved, so these links match any technology.",
  /** C-HP-ANYTECH-NOTE-LINK, to `/settings#job-criteria`. */
  anyTechNoteLink: "Add job criteria",
  /** C-HP-LINK-LI. */
  linkLinkedIn: "LinkedIn posts",
  /** C-HP-LINK-G. */
  linkGoogle: "Google posts",
  /** C-HP-LINK-LI-SR. */
  linkLinkedInSr: (family: string, group: string) => `LinkedIn posts for ${family} roles, ${group} ${NEW_TAB}`,
  /** C-HP-LINK-G-SR. */
  linkGoogleSr: (family: string, group: string) => `Google posts for ${family} roles, ${group} ${NEW_TAB}`,
  /** C-HP-ALERTQ-TOGGLE. */
  alertsToggle: "Google Alerts query",
  /** C-HP-ALERTQ-TOGGLE-SR. */
  alertsToggleSr: (group: string) => `Google Alerts query for ${group}`,
  /** C-HP-ALERTQ-HOWTO (before Phase 3). */
  alertsHowTo: 'Create an alert with this query and set "Deliver to" to "RSS feed".',
  /** C-HP-ALERTQ-LABEL. */
  queryLabel: "Hiring query",
  /** C-HP-ALERTQ-BLOCK-SR. */
  queryBlockSr: (group: string) => `Hiring query for ${group}`,
  /** C-HP-COPY-SR. */
  copySr: (group: string) => `Copy hiring query for ${group}`,
  /** C-HP-LIVE-COPIED. */
  liveCopied: "Hiring query copied.",
  /** C-HP-NOFAMILY-TITLE. */
  noFamilyTitle: "No role family to search for",
  /** C-HP-NOFAMILY-BODY. */
  noFamilyBody: "Hiring searches need job titles, and Other has none. Choose another role family in your job criteria.",
  /** C-HP-NOFAMILY-ACTION, to `/settings#job-criteria`. */
  noFamilyAction: "Choose role families",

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
