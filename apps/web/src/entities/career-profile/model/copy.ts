/** Career Profile copy from design-spec.r2.md, copy catalogue. Exact strings. */
export const careerProfileCopy = {
  pageTitle: "Career Profile",
  uploadDisabled: "Approve Anthropic before uploading your resume.", // C-PROFILE-1
  drafting: (filename: string) => `Drafting your Career Profile from ${filename}…`, // C-PROFILE-2
  draftNotice:
    "This is a draft. Nothing in it is used for documents or answers until you approve it. Check every fact: documents can only claim what's here.", // C-PROFILE-3
  draftingFailed: "Couldn't draft a Career Profile from this file.", // C-PROFILE-4
  tryAgain: "Try again",
  approved: (date: string) => `Approved on ${date}. Tailored Documents use only these facts.`, // C-PROFILE-5
  wrongFile: "Upload a PDF or DOCX resume up to 5 MB.", // C-VAL-PROFILE-1
  draftVersionNotice: (n: number) =>
    `Version ${n} is a draft. Version ${n - 1} stays in use until you approve this one. Applications already sent keep the version they used.`, // C-PROFILE-6
  inUseLine: (n: number, date: string) => `In use: version ${n}, approved ${date}.`, // C-PROFILE-7
  emptyFact: "Enter the fact or remove it.", // C-VAL-PROFILE-2
  pollingTimedOut: "This is taking longer than usual. Refresh later to see the result.", // C-ERR-4
  versionLabel: (n: number) => `Version ${n}`,
  approveProfile: "Approve Career Profile",
  approveVersion: (n: number) => `Approve version ${n}`,
  editProfile: "Edit Career Profile",
  continueEditing: "Continue editing draft",
  discardDraft: "Discard draft",
  saveDraft: "Save draft",
  cancel: "Cancel",
  addFact: "Add fact",
  remove: "Remove",
  versionHistory: "Version history",
  draftSaved: (n: number) => `Draft version ${n} saved. Approve it to use it.`,
  versionApproved: (n: number) => `Version ${n} approved. New Tailored Documents use it.`,
  confirmApproveFirst: {
    title: "Approve your Career Profile?",
    body: "Every Tailored Document will be built from these facts only.",
    confirm: "Approve",
  }, // C-CONFIRM-1
  confirmApproveVersion: (n: number) => ({
    title: `Approve version ${n}?`,
    body: `New Tailored Documents will use version ${n} only. Applications already sent keep the version they used.`,
    confirm: `Approve version ${n}`,
  }), // C-CONFIRM-16
  confirmDiscard: (n: number) => ({
    title: `Discard draft version ${n}?`,
    body: `Your edits are deleted. Version ${n - 1} stays in use.`,
    confirm: "Discard draft",
  }), // C-CONFIRM-17
} as const
