import type { JobCriteriaListName } from "@/entities/candidate-settings"

/** EPIC-0004 copy deck, keyed by slot (copy-deck.md). Fixed strings are byte-exact. */
export const jobCriteriaCopy = {
  /** C-JC-SEC-TITLE */
  title: "Job criteria",
  /** C-JC-SEC-DESC */
  description: "Eve ranks an eligible posting only if it meets these criteria. Saving re-checks the postings Eve already found.",
  /** C-JC-MATCH-LABEL */
  matchLabel: "Minimum core Match",
  /** C-JC-MATCH-SUFFIX */
  matchSuffix: "%",
  /** C-JC-MATCH-HELP */
  matchHelp: "Percent of a role's core responsibilities your Career Profile must cover. The default is 70.",
  /** C-JC-MATCH-ERR */
  matchError: "Enter a whole number from 1 to 100.",
  listLabel: {
    /** C-JC-FW-LABEL */
    frameworks: "Frameworks",
    /** C-JC-TECH-LABEL */
    technologies: "Technologies",
  } satisfies Record<JobCriteriaListName, string>,
  listHelp: {
    /** C-JC-FW-HELP */
    frameworks: "Eve ranks postings that mention any one entry from either list. Spellings like React.js count as React.",
    /** C-JC-TECH-HELP */
    technologies: "Languages, platforms and tools. Same rule as Frameworks.",
  } satisfies Record<JobCriteriaListName, string>,
  placeholder: {
    /** C-JC-FW-PLACEHOLDER */
    frameworks: "e.g. React",
    /** C-JC-TECH-PLACEHOLDER */
    technologies: "e.g. TypeScript",
  } satisfies Record<JobCriteriaListName, string>,
  /** C-JC-LIST-COUNT */
  count: (n: number) => `${n} of 20`,
  /** C-JC-LIST-ADD */
  add: "Add",
  /** C-JC-LIST-ADD-SR */
  addTo: (list: string) => `Add to ${list}`,
  /** C-JC-LIST-EMPTY */
  listEmpty: "None added.",
  /** C-JC-TECH-OFF */
  technologyOff: "With both lists empty, Eve doesn't skip postings for technology.",
  /** C-JC-CHIP-REMOVE-SR */
  remove: (entry: string, list: string) => `Remove ${entry} from ${list}`,
  /** C-JC-LIVE-ADDED */
  liveAdded: (entry: string, list: string, n: number) => `Added ${entry} to ${list}. ${n} of 20.`,
  /** C-JC-LIVE-REMOVED */
  liveRemoved: (entry: string, list: string, n: number) => `Removed ${entry} from ${list}. ${n} of 20.`,
  entryError: {
    /** C-JC-ERR-EMPTY */
    empty: "Enter a name to add.",
    /** C-JC-ERR-FULL */
    full: "This list is full at 20 entries. Remove one to add another.",
    /** C-JC-ERR-LONG */
    long: "Use 40 characters or fewer for each entry.",
    /** C-JC-ERR-CHARS (no final full stop, on purpose) */
    chars: "Use only letters, digits, spaces and these symbols: . + # - / _",
    /** C-JC-ERR-DUP */
    duplicate: "Already in your list.",
  },
  /** C-JC-ERR-DUP-SERVER */
  duplicateServer: (entry: string) => `"${entry}" repeats another entry. Remove one to save.`,
  /** C-JC-SAVE */
  save: "Save changes",
  /** C-JC-SAVING */
  saving: "Saving…",
  /** C-JC-SAVED */
  saved: "Saved.",
  /** C-JC-SAVE-ERR-NET */
  saveFailed: "Couldn't save your job criteria. Nothing changed. Try again.",
  /** C-JC-CONFLICT */
  conflict: "Job criteria changed elsewhere. Reload to see the saved values. Your edits here aren't saved.",
  /** C-JC-CONFLICT-ACTION */
  conflictAction: "Reload job criteria",
} as const
