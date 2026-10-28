import { useEffect, useRef, type Ref } from "react"
import { CirclePause, ShieldCheck, ShieldQuestionMark } from "lucide-react"

import { stackPostsCopy as c, type AlertFeeds } from "@/entities/stack-post"
import { Button } from "@/shared/ui/button"
import { QuietEmpty, Section, SectionNote } from "@/shared/ui/section"
import { usePermittedUseDialog } from "../model/use-permitted-use-dialog"
import { FeedsList } from "./feeds-list"
import { VerifyAlertSourceDialog } from "./verify-alert-source-dialog"

export const ALERT_FEEDS_SECTION_ID = "alert-feeds"

/**
 * Stack posts Alert feeds (`#alert-feeds`, EPIC-0008 design-spec S1, B1). The
 * session Candidate's own permitted-use record decides the state; nothing is
 * chosen by role and no text names another person, a shared record or the
 * Hiring list (AC 7.1, 7.2).
 * - `verification === null`, no feeds: the not-recorded panel with a filled
 *   Record button. No list and no form (registration would answer 409).
 * - `verification === null`, saved feeds (registered before EPIC-0008, OD-7):
 *   the same panel with the "{n} saved feeds" body, then a read-only "Your
 *   feeds" with Remove only.
 * - recorded: one line with the date and an outline Update, then "Your feeds"
 *   with the form. The basis shows only in the dialog (AC 1.6).
 * `content` fills the section while the feeds load or after they failed, so
 * the panel never flashes before the recorded line.
 */
export function AlertFeedsSection({
  data,
  globalPaused,
  content,
  headingRef,
}: {
  data: AlertFeeds | undefined
  globalPaused: boolean
  content?: React.ReactNode
  headingRef?: Ref<HTMLHeadingElement>
}) {
  return (
    <Section
      id={ALERT_FEEDS_SECTION_ID}
      title={c.feedsSectionTitle}
      description={c.feedsDesc}
      headingProps={{ tabIndex: -1, ref: headingRef }}
    >
      {data ? <AlertFeedsBody data={data} globalPaused={globalPaused} /> : content}
    </Section>
  )
}

function AlertFeedsBody({ data, globalPaused }: { data: AlertFeeds; globalPaused: boolean }) {
  const { dialog, open, close, recordRef, updateRef, formRef } = usePermittedUseDialog(data.verification !== null)
  const savedFeedCount = data.verification === null ? data.feeds.length : null
  const previousSavedFeedCount = useRef(savedFeedCount)

  /**
   * Read-only variant: removing the last saved feed unmounts "Your feeds" (and its
   * confirm dialog) with it, so focus goes to the Record button here, once the
   * panel has rendered with the zero-feed body (design-spec component inventory).
   */
  useEffect(() => {
    const before = previousSavedFeedCount.current
    previousSavedFeedCount.current = savedFeedCount
    if (before !== null && before > 0 && savedFeedCount === 0) recordRef.current?.focus()
  }, [savedFeedCount, recordRef])

  return (
    <div className="flex flex-col gap-4">
      {globalPaused && (
        <SectionNote className="flex items-start gap-2 text-[0.8125rem]">
          <CirclePause aria-hidden="true" className="mt-0.5 size-4 shrink-0 text-muted-foreground" />
          <p>{c.paused}</p>
        </SectionNote>
      )}
      {data.verification ? (
        <>
          <div className="flex flex-wrap items-center gap-x-3 gap-y-2">
            <p className="flex items-center gap-1.5 text-sm">
              <ShieldCheck aria-hidden="true" className="size-4 shrink-0 text-success-text" />
              {c.verifyRecorded(data.verification.verifiedOn)}
            </p>
            <Button ref={updateRef} variant="outline" size="sm" aria-label={c.verifyUpdateSr} onClick={() => open("update")}>
              {c.verifyUpdate}
            </Button>
          </div>
          <FeedsList feeds={data.feeds} formRef={formRef} />
        </>
      ) : (
        <>
          <QuietEmpty
            icon={<ShieldQuestionMark />}
            titleAs="h3"
            title={c.verifyMissingTitle}
            description={data.feeds.length > 0 ? c.verifyMissingBodyHasFeeds(data.feeds.length) : c.verifyMissingBody}
            action={
              <Button ref={recordRef} className="w-full sm:w-auto" onClick={() => open("record")}>
                {c.verifyMissingAction}
              </Button>
            }
            className="[&>div:last-child]:w-full sm:[&>div:last-child]:w-auto"
          />
          {data.feeds.length > 0 && <FeedsList feeds={data.feeds} canAdd={false} />}
        </>
      )}
      <VerifyAlertSourceDialog
        list="stack"
        open={dialog !== "closed"}
        current={dialog === "update" ? data.verification : null}
        onClose={close}
      />
    </div>
  )
}
