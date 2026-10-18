/** Approved Answers copy from design-spec.r2.md, copy catalogue. Exact strings. */
export const approvedAnswerCopy = {
  pageTitle: "Approved Answers",
  emptyTitle: "No Approved Answers yet", // C-ANS-1
  emptyText: "A required question without an Approved Answer blocks the Application. Add the ones you know now.",
  addAnswer: "Add answer",
  sensitiveHelp:
    "Used only where a form asks. If a sensitive question has no answer here, the Application is blocked. Nothing is inferred.", // C-ANS-2
  grossHelp:
    "Entered when a form asks for expected gross salary. Questions this policy doesn't cover block the Application.", // C-ANS-3
  netHelp: "Your target take-home pay. Kept for reference and never entered into a gross-salary field.", // C-ANS-4
  currentHelp: "Leave empty to keep it private. Forms that require it will be blocked.", // C-ANS-5
  currentEmpty: "Not approved. Forms that require it will be blocked.",
  emptyValue: "Enter an answer.", // C-VAL-ANS-1
  emptyQuestion: "Enter the question as the form asks it.", // C-VAL-ANS-2
  confirmDelete: {
    title: "Delete this Approved Answer?",
    body: "Forms that ask this question will be blocked until you add it again.",
    confirm: "Delete answer",
  }, // C-CONFIRM-14
  saved: "Saved.",
  saveAnswer: "Save answer",
  cancel: "Cancel",
  edit: "Edit",
  delete: "Delete",
  grossCardTitle: "Gross-salary policy",
  currentCardTitle: "Current salary",
  netCardTitle: "Preferred pay (net)",
  netBadge: "Never entered into a form",
  perYear: "per year",
  perMonth: "per month",
  perMonthNet: "per month net",
} as const
