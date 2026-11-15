import { Section } from "@/shared/ui/section"
import { addJobLinkCopy } from "../model/add-job-link-copy"
import { PasteJobLinkForm } from "./paste-job-link-form"

/**
 * "Add a job link" as an inline section (Home). `/postings` opens the same form in
 * a dialog instead (`AddJobLinkDialog`); both read their strings from
 * `model/add-job-link-copy.ts`.
 *
 * Input group with the Link2 icon and "Check link". Validation shows inline under
 * the field; focus returns to it. The C-LINK-2 and EPIC-0006 B7 hidden status lines
 * live in `PasteJobLinkForm`.
 */
export function AddJobLink({ className }: { className?: string }) {
  return (
    <Section title={addJobLinkCopy.title} className={className}>
      <div className="max-w-xl">
        <PasteJobLinkForm kind="add" label={addJobLinkCopy.label} help={addJobLinkCopy.help} />
      </div>
    </Section>
  )
}
