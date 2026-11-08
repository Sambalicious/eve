/** Copy deck: Shell and navigation (nav.*, needs.*). Labels marked PROPOSAL in the deck stay editable here. */
export const navCopy = {
  item: {
    home: "Home",
    jobs: "Jobs",
    findJobs: "Find jobs",
    applications: "Applications",
    profile: "Profile",
    settings: "Settings",
    /** PROPOSAL */
    gate: "Check first sends",
    /** PROPOSAL */
    blocked: "Blocked",
    /** PROPOSAL */
    uncertain: "Unsure sends",
    formAnswers: "Form answers",
    pauseCost: "Pause and cost",
  },
  groupAutomatic: "Automatic applying",
  needsYouEntry: "Needs you",
} as const

/** `needs.*.label` and `.link` (PROPOSAL): one row per kind. */
export const needsCopy = {
  blocked: {
    label: (n: number) => (n === 1 ? "1 application is stuck" : `${n} applications are stuck`),
    link: "Open Blocked",
  },
  uncertain: {
    label: (n: number) => (n === 1 ? "1 send Eve is unsure about" : `${n} sends Eve is unsure about`),
    link: "Open Unsure sends",
  },
  sameCompany: {
    label: (n: number) =>
      n === 1 ? "1 application is on hold for the same company" : `${n} applications are on hold for the same company`,
    link: "Open Blocked",
  },
  sample: {
    label: (n: number) => (n === 1 ? "1 sample is waiting for your review" : `${n} samples are waiting for your review`),
    link: "Open Check first sends",
  },
} as const
