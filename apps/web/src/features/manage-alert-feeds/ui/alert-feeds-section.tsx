import { useRef, useState, type Ref } from "react"
import { CircleAlert, CirclePause, Info, ShieldCheck, ShieldQuestionMark } from "lucide-react"

import { stackPostsCopy as c, type AlertFeed, type AlertFeeds } from "@/entities/stack-post"
import { Alert, AlertTitle } from "@/shared/ui/alert"
import { Badge } from "@/shared/ui/badge"
import { Button } from "@/shared/ui/button"
import { ConfirmDialog } from "@/shared/ui/confirm-dialog"
import { Section, SectionNote } from "@/shared/ui/section"
import { useReducedMotion } from "@/shared/lib/use-reduced-motion"
import { useRemoveFeed } from "../model/use-alert-feed-writes"
import { feedName } from "../model/feed-name"
import { useFeedRowPresence } from "../model/use-feed-row-presence"
import { FeedRow } from "./feed-row"
import { RegisterFeedForm, type RegisterFeedFormHandle } from "./register-feed-form"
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

function FeedsList({ feeds }: { feeds: readonly AlertFeed[] }) {
  const [removing, setRemoving] = useState<AlertFeed | null>(null)
  const [removeAlert, setRemoveAlert] = useState<string | null>(null)
  const removeRefs = useRef(new Map<string, HTMLButtonElement>())
  const formRef = useRef<RegisterFeedFormHandle>(null)
  /** Where the confirm dialog returns focus: the opening Remove button, or after a removal the next control (never the fading row). */
  const returnFocusRef = useRef<HTMLElement | null>(null)
  const { remove, isRemoving } = useRemoveFeed()
  const rows = useFeedRowPresence(feeds, useReducedMotion())

  const close = () => {
    setRemoving(null)
    setRemoveAlert(null)
  }

  /**
   * Focus after removal: the next row's Remove, else the previous row's, else
   * the URL input (design-spec F5 step 4). Set before the dialog closes, so the
   * dialog's own focus return goes there and never to the removed row, which
   * stays in the DOM for its 120ms fade (N-1).
   */
  const focusAfterRemoval = (index: number) => {
    const next = feeds[index + 1] ?? feeds[index - 1]
    const target = (next && removeRefs.current.get(next.id)) ?? formRef.current?.urlInput() ?? null
    returnFocusRef.current = target
    requestAnimationFrame(() => target?.focus())
  }

  const confirmRemove = () => {
    if (!removing) return
    const index = feeds.findIndex((feed) => feed.id === removing.id)
    setRemoveAlert(null)
    remove(removing.id, {
      onDone: () => {
        focusAfterRemoval(index)
        close()
      },
      onFailed: (failure) => {
        if (failure.kind === "signed_out") return
        setRemoveAlert(failure.kind === "message" ? failure.message : c.removeErrNet)
      },
    })
  }

  return (
    <div className="flex flex-col border-t pt-4">
      <div className="flex items-baseline justify-between gap-4">
        <h3 className="text-sm font-semibold">{c.feedsTitle}</h3>
        <span className="text-[0.8125rem] text-muted-foreground tabular-nums">{c.feedsCount(feeds.length)}</span>
      </div>
      {rows.length > 0 ? (
        <>
          <p className="mt-1 flex items-start gap-1.5 text-[0.8125rem] text-muted-foreground">
            <Info aria-hidden="true" className="mt-0.5 size-3.5 shrink-0" />
            {c.feedsChangeHelp}
          </p>
          <ul aria-label={c.feedsTitle} className="mt-2 flex flex-col divide-y border-y">
            {rows.map(({ item: feed, phase }) => (
              <FeedRow
                key={feed.id}
                feed={feed}
                phase={phase}
                removeRef={(node) => {
                  if (node) removeRefs.current.set(feed.id, node)
                  else removeRefs.current.delete(feed.id)
                }}
                onRemove={() => {
                  setRemoveAlert(null)
                  returnFocusRef.current = removeRefs.current.get(feed.id) ?? null
                  setRemoving(feed)
                }}
              />
            ))}
          </ul>
        </>
      ) : (
        <p className="mt-2 text-[0.8125rem] text-muted-foreground">{c.feedsNone}</p>
      )}
      <RegisterFeedForm ref={formRef} feedCount={feeds.length} />
      <ConfirmDialog
        open={removing !== null}
        onOpenChange={(open) => !open && close()}
        title={c.removeTitle}
        body={removing ? c.removeBody(feedName(removing), removing.maskedUrl) : ""}
        confirmLabel={c.removeConfirm}
        pendingLabel={c.removeConfirm}
        isPending={isRemoving}
        finalFocus={returnFocusRef}
        destructive
        onConfirm={confirmRemove}
        alert={
          removeAlert && (
            <Alert variant="destructive">
              <CircleAlert aria-hidden="true" />
              <AlertTitle>{removeAlert}</AlertTitle>
            </Alert>
          )
        }
      />
    </div>
  )
}
