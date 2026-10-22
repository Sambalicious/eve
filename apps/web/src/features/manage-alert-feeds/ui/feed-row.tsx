import type { Ref } from "react"
import { CircleX, Clock, Trash2 } from "lucide-react"

import { stackPostsCopy as c, type AlertFeed } from "@/entities/stack-post"
import { Badge } from "@/shared/ui/badge"
import { Button } from "@/shared/ui/button"
import { feedName } from "../model/feed-name"

/** The mask in mono: visible "…654321", read as "feed ending 6 5 4 3 2 1". */
export function MaskedUrl({ maskedUrl }: { maskedUrl: string }) {
  return (
    <span className="font-mono text-[0.78125rem] whitespace-nowrap text-muted-foreground">
      <span aria-hidden="true">{maskedUrl}</span>
      <span className="sr-only">{c.feedEnding(maskedUrl)}</span>
    </span>
  )
}

/**
 * One Alert feed (design-spec B2, F5): name and mask, then a quiet last-read
 * line or the Failing badge with its reason. No edit, reveal or copy-URL
 * control (D-E5-5). Remove is a visible ghost button.
 */
export function FeedRow({ feed, onRemove, removeRef }: { feed: AlertFeed; onRemove: () => void; removeRef?: Ref<HTMLButtonElement> }) {
  const name = feedName(feed)
  return (
    <li
      aria-label={c.feedRowName(name, feed.maskedUrl)}
      className="grid grid-cols-[minmax(0,1fr)_auto] items-start gap-x-4 gap-y-1 py-3 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.4fr)_auto]"
    >
      <div className="flex min-w-0 flex-wrap items-baseline gap-x-2">
        <span className="text-sm font-medium [overflow-wrap:anywhere]">{name}</span>
        <MaskedUrl maskedUrl={feed.maskedUrl} />
      </div>
      <div className="col-start-1 row-start-2 flex min-w-0 flex-col gap-1 text-[0.8125rem] text-muted-foreground lg:col-start-2 lg:row-start-1">
        {feed.failure && (
          <p className="flex flex-wrap items-center gap-x-2 gap-y-1">
            <Badge variant="destructive">
              <CircleX aria-hidden="true" />
              {c.feedFailing}
            </Badge>
            <span className="text-foreground">{c.feedFailReason(feed.failure.reason, feed.failure.at)}</span>
          </p>
        )}
        {feed.lastReadAt && (
          <p className="flex items-center gap-1.5 tabular-nums">
            {!feed.failure && <Clock aria-hidden="true" className="size-3.5 shrink-0" />}
            {c.feedLastRead(feed.lastReadAt)}
          </p>
        )}
      </div>
      <Button
        ref={removeRef}
        variant="ghost"
        size="sm"
        className="col-start-2 row-span-2 row-start-1 lg:col-start-3 lg:row-span-1"
        aria-label={c.feedRemoveSr(name, feed.maskedUrl)}
        onClick={onRemove}
      >
        <Trash2 aria-hidden="true" />
        {c.feedRemove}
      </Button>
    </li>
  )
}
