import { CircleAlert, LoaderCircle } from "lucide-react"

import { careerProfileCopy, hasDraftingTimedOut, type ResumeDrafting } from "@/entities/career-profile"
import { actionFailedMessage } from "@/shared/lib/action-failed"

/**
 * The in-place status line for background drafting (`aria-live="polite"`).
 * Drafting shows C-PROFILE-2, or C-ERR-4 after the polling limit. Failure
 * shows C-PROFILE-4; "Try again" is the drop zone below it.
 *
 * `storage_error` (contract v1.2.0) is a server fault, not a problem with the
 * file, so C-PROFILE-4 ("from this file") would misstate the cause. The design
 * has no copy for it; the page shows the generic C-ERR-2 the upload itself
 * shows for that failure (OPEN[designer] in the frontend rerun report).
 */
export function DraftingStatus({ drafting }: { drafting: ResumeDrafting }) {
  return (
    <div aria-live="polite" className="text-sm">
      {drafting.status === "drafting" ? (
        <p className="flex items-center gap-2">
          <LoaderCircle aria-hidden="true" className="size-4 shrink-0 animate-spin motion-reduce:animate-none" />
          <span className="[overflow-wrap:anywhere]">
            {hasDraftingTimedOut(drafting.startedAt)
              ? careerProfileCopy.pollingTimedOut
              : careerProfileCopy.drafting(drafting.filename)}
          </span>
        </p>
      ) : (
        <p role="alert" className="flex items-start gap-2 text-destructive-text">
          <CircleAlert aria-hidden="true" className="mt-0.5 size-4 shrink-0" />
          {failedMessage(drafting)}
        </p>
      )}
    </div>
  )
}

function failedMessage(drafting: ResumeDrafting): string {
  return drafting.failureReason === "storage_error"
    ? actionFailedMessage("upload your resume")
    : careerProfileCopy.draftingFailed
}
