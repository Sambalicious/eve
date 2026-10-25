import { useEffect, useRef, useState, type ReactNode } from "react"
import { CirclePause, ShieldCheck, ShieldQuestionMark } from "lucide-react"

import { hiringCopy as h, type AlertFeeds } from "@/entities/stack-post"
import { Button } from "@/shared/ui/button"
import { QuietEmpty, Section, SectionNote } from "@/shared/ui/section"
import { FeedsList } from "./feeds-list"
import type { RegisterFeedFormHandle } from "./register-feed-form"
import { VerifyAlertSourceDialog } from "./verify-alert-source-dialog"

export const HIRING_ALERT_FEEDS_SECTION_ID = "hiring-alert-feeds"

/**
 * Hiring Alert feeds (`#hiring-alert-feeds`, EPIC-0007 design-spec r2 B3, H6,
 * H6b). Every Candidate sees her own state; nothing is chosen by role and no
 * text names another person or a shared record (D12, D14).
 * - `verification === null`: the not-recorded panel with an outline Record
 *   button that opens the permitted-use dialog empty. No form and no list.
 * - recorded: one line with the date and an outline Update button (dialog
 *   pre-filled), then "Your feeds" with its own "{n} of 10" and the form.
 * `content` fills the section while the feeds load or after they failed, so
 * the panel never flashes before the recorded line.
 */
export function HiringAlertFeedsSection({
  data,
  globalPaused,
  content,
}: {
  data: AlertFeeds | undefined
  globalPaused: boolean
  content: ReactNode
}) {
  return (
    <Section
      id={HIRING_ALERT_FEEDS_SECTION_ID}
      title={h.feedsSectionTitle}
      description={<p>{h.feedsDesc}</p>}
      headingProps={{ tabIndex: -1 }}
    >
      {data ? <HiringFeedsBody data={data} globalPaused={globalPaused} /> : content}
    </Section>
  )
}

function HiringFeedsBody({ data, globalPaused }: { data: AlertFeeds; globalPaused: boolean }) {
  const [dialog, setDialog] = useState<"closed" | "record" | "update">("closed")
  const recordRef = useRef<HTMLButtonElement>(null)
  const updateRef = useRef<HTMLButtonElement>(null)
  const formRef = useRef<RegisterFeedFormHandle>(null)

  /** Set by a first record; consumed once the recorded branch, and so Feed URL, has rendered. */
  const [focusUrlPending, setFocusUrlPending] = useState(false)
  const recorded = data.verification !== null

  /**
   * Focus after the dialog (H6b steps 6 and 9): a first record goes to Feed URL,
   * the next step; an update, Cancel or Escape goes back to the opener, which is
   * on the page already. Feed URL only exists once the saved feeds reach this
   * component, and React Query delivers them on its own tick, which a browser
   * may run after the next frame (P3-G-06). So a first record waits for the
   * render that mounts the form instead of guessing a frame.
   */
  const close = (saved: boolean) => {
    const opened = dialog
    setDialog("closed")
    if (saved && opened === "record") return setFocusUrlPending(true)
    requestAnimationFrame(() => (opened === "record" ? recordRef : updateRef).current?.focus())
  }

  useEffect(() => {
    if (!focusUrlPending || !recorded) return
    const input = formRef.current?.urlInput()
    if (!input) return
    input.focus()
    setFocusUrlPending(false)
  }, [focusUrlPending, recorded])

  return (
    <div className="flex flex-col gap-4">
      {globalPaused && (
        <SectionNote className="flex items-start gap-2 text-[0.8125rem]">
          <CirclePause aria-hidden="true" className="mt-0.5 size-4 shrink-0 text-muted-foreground" />
          <p>{h.paused}</p>
        </SectionNote>
      )}
      {data.verification ? (
        <>
          <div className="flex flex-wrap items-center gap-x-3 gap-y-2">
            <p className="flex items-center gap-1.5 text-sm">
              <ShieldCheck aria-hidden="true" className="size-4 shrink-0 text-success-text" />
              {h.verifyDone(data.verification.verifiedOn)}
            </p>
            <Button ref={updateRef} variant="outline" size="sm" aria-label={h.verifyUpdateSr} onClick={() => setDialog("update")}>
              {h.verifyUpdate}
            </Button>
          </div>
          <FeedsList feeds={data.feeds} list="hiring" formRef={formRef} />
        </>
      ) : (
        <QuietEmpty
          icon={<ShieldQuestionMark />}
          titleAs="h3"
          title={h.verifyMissingTitle}
          description={h.verifyMissingBody}
          action={
            <Button ref={recordRef} variant="outline" className="w-full sm:w-auto" onClick={() => setDialog("record")}>
              {h.verifyMissingAction}
            </Button>
          }
          className="[&>div:last-child]:w-full sm:[&>div:last-child]:w-auto"
        />
      )}
      <VerifyAlertSourceDialog
        list="hiring"
        open={dialog !== "closed"}
        current={dialog === "update" ? data.verification : null}
        onClose={close}
      />
    </div>
  )
}
