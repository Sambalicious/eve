import { useId } from "react"

import { hiringCopy as h } from "@/entities/stack-post"
import { Section } from "@/shared/ui/section"
import { PasteJobLinkForm } from "./paste-job-link-form"

export const CHECK_THIS_JOB_SECTION_ID = "check-this-job"

/**
 * Check this job (EPIC-0007 design-spec r1 B2, H4, H5): the paste form under
 * the section's one help line. `hintShown` is true only while the Hiring
 * search links note C-HP-HINT is on screen (Phase 1); until then, and in every
 * other state, the help is C-HP-CHECK-HELP-SOLO.
 */
export function CheckThisJobSection({
  hintShown = false,
}: {
  hintShown?: boolean
}) {
  const helpId = useId()
  return (
    <Section
      id={CHECK_THIS_JOB_SECTION_ID}
      title={h.checkTitle}
      description={
        <p id={helpId}>{hintShown ? h.checkHelp : h.checkHelpSolo}</p>
      }
      headingProps={{ tabIndex: -1 }}
    >
      <div className="max-w-xl">
        <PasteJobLinkForm
          kind="check"
          label={h.checkUrlLabel}
          describedBy={helpId}
        />
      </div>
    </Section>
  )
}
