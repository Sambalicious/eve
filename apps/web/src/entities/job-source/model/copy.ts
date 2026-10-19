import { formatWatDate } from "@/shared/lib/format-wat"

/** Copy from design-spec.r4.md (C-SRC-*, C-CONFIRM-20, C-VAL-SRC-1). Exact strings. */
export const jobSourceCopy = {
  pageTitle: "Job Sources",
  employerListHeading: "Employer list",
  /** C-SRC-5. */
  employerListHelp:
    "Companies on Greenhouse, Lever or Ashby that hire senior frontend or lead roles remotely. The assistant checks their job boards every morning once you approve the list.",
  /** C-SRC-6. */
  notApproved: "Not approved yet. The daily 08:00 WAT discovery stays off until you approve this list. Pasted links still work.",
  /** C-SRC-7. */
  approved: (approvedAt: string, n: number) =>
    `Approved on ${formatWatDate(approvedAt)}. Discovery checks these ${n} companies every day at 08:00 WAT.`,
  companyCount: (n: number) => `${n} companies`,
  approveButton: "Approve employer list",
  /** C-CONFIRM-20. */
  confirm: {
    title: "Approve this employer list?",
    body: (n: number) =>
      `The assistant will check these ${n} companies' job boards every day at 08:00 WAT and apply to eligible, strong-Match roles under your rules.`,
    confirm: "Approve list",
  },
  /** C-SRC-9. */
  approvedToast: "Employer list approved. Discovery starts at 08:00 WAT.",
  /** C-SRC-8 and its link. */
  discoveryOff: "Daily discovery is off until you approve the employer list.",
  reviewTheList: "Review the list",
  nextDiscovery: "Next discovery: 08:00 WAT",
  remoteBoardsHeading: "Remote-job boards",
  remoteBoardType: "Remote-job board",
  /** C-SRC-2 and C-SRC-4. */
  verified: (date: string, basis: string) => `Verified ${formatWatDate(date)}: ${basis}`,
  notVerified: "Not verified",
  /** C-SRC-3. */
  enableRefused: "Verify this Job Source for permitted use before enabling it.",
  markVerified: "Mark verified",
  verifyDialog: {
    date: "Verification date",
    basis: "Basis for permitted use",
    /** C-VAL-SRC-1. */
    dateMissing: "Enter the verification date.",
    basisMissing: "Enter the basis for permitted use.",
  },
} as const
