import { useRef, useState, type Ref } from "react"
import { CirclePause, ShieldCheck, ShieldQuestionMark } from "lucide-react"

import { stackPostsCopy as c, type AlertFeeds } from "@/entities/stack-post"
import { Badge } from "@/shared/ui/badge"
import { Button } from "@/shared/ui/button"
import { Section, SectionNote } from "@/shared/ui/section"
import { FeedsList } from "./feeds-list"
import { VerifyAlertSourceDialog } from "./verify-alert-source-dialog"

export const ALERT_FEEDS_SECTION_ID = "alert-feeds"

/**
 * Alert feeds (`#alert-feeds`, design-spec B2): the pause note, the
 * verification row, then (verified only) the feed list and registration form.
 * `content` is the section body for the loading and error states.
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
  const [verifying, setVerifying] = useState(false)
  const verifyButtonRef = useRef<HTMLButtonElement>(null)
  return (
    <div className="flex flex-col gap-4">
      {globalPaused && (
        <SectionNote className="flex items-start gap-2 text-[0.8125rem]">
          <CirclePause aria-hidden="true" className="mt-0.5 size-4 shrink-0 text-muted-foreground" />
          <p>{c.paused}</p>
        </SectionNote>
      )}
      <div className="flex flex-col gap-3 sm:flex-row sm:flex-wrap sm:items-start sm:justify-between">
        <div className="flex min-w-0 flex-col items-start gap-1.5">
          <span className="text-sm font-medium">{c.verifySource}</span>
          {data.verification ? (
            <>
              <Badge variant="success">
                <ShieldCheck aria-hidden="true" />
                {c.verifiedBadge}
              </Badge>
              <p className="max-w-[72ch] text-sm [overflow-wrap:anywhere]">
                {c.verifyRecord(data.verification.verifiedOn, data.verification.basis)}
              </p>
            </>
          ) : (
            <>
              <Badge variant="outline">
                <ShieldQuestionMark aria-hidden="true" />
                {c.notVerified}
              </Badge>
              <p className="max-w-[72ch] text-[0.8125rem] text-muted-foreground">{c.verifyWhy}</p>
            </>
          )}
        </div>
        <Button
          ref={verifyButtonRef}
          variant={data.verification ? "outline" : "default"}
          className="w-full sm:w-auto"
          onClick={() => setVerifying(true)}
        >
          {data.verification ? c.verifyUpdate : c.verifyAction}
        </Button>
      </div>
      {data.verification && <FeedsList feeds={data.feeds} />}
      <VerifyAlertSourceDialog
        open={verifying}
        current={data.verification}
        onClose={() => {
          setVerifying(false)
          requestAnimationFrame(() => verifyButtonRef.current?.focus())
        }}
      />
    </div>
  )
}
