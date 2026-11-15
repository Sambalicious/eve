/**
 * "Add a job link" strings, byte for byte. The Home section (`AddJobLink`) and the
 * `/postings` dialog (`AddJobLinkDialog`) show the same title, field label and help.
 * The help has no copy-deck slot: it stays a proposal, with no automation or Manual
 * Application wording.
 */
export const addJobLinkCopy = {
  /** Section heading on Home, the dialog title and its trigger's name. */
  title: "Add a job link",
  /** The field's label, read by assistive tech. */
  label: "Job link",
  help: "Paste a link to a job. Eve checks how well it fits your profile.",
} as const
